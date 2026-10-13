#ifndef WIZARDRY_MONITOR_WORKER_H
#define WIZARDRY_MONITOR_WORKER_H
/* Host-owned, finite command job. No PID from disk is ever signaled.
 * Keep the child unreaped until group cleanup: its reserved PID prevents a
 * different process group from acquiring that identity during cancellation. */
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define WM_OUTPUT_LIMIT 65536
static volatile sig_atomic_t wm_interrupted = 0;
static void wm_interrupt(int sig) { (void)sig; wm_interrupted = 1; }
static double wm_clock(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t) != 0) return -1;
    return (double)t.tv_sec + (double)t.tv_nsec / 1000000000.0;
}
static int wm_drain(int fd, FILE *file, size_t *used) {
    char bytes[4096];
    for (int turn=0; turn<16; turn++) {
        ssize_t n=read(fd,bytes,sizeof bytes);
        if (n==0) return 0;
        if (n<0) return errno==EAGAIN || errno==EWOULDBLOCK || errno==EINTR ? 1 : -1;
        size_t keep=(size_t)n;
        if (keep>WM_OUTPUT_LIMIT-*used) keep=WM_OUTPUT_LIMIT-*used;
        if (keep && fwrite(bytes,1,keep,file)!=keep) return -1;
        *used+=keep;
    }
    return 1;
}
static int wizardry_monitor_worker(const char *directory, const char *seconds) {
    char *end=NULL; long duration=strtol(seconds,&end,10);
    if (!seconds[0] || !end || *end || duration<1 || duration>86400) return 64;
    /* The backend creates a private directory and chdir gives this invocation
     * one stable directory identity even if its outer pathname is renamed. */
    struct stat info;
    if (lstat(directory,&info)!=0 || !S_ISDIR(info.st_mode) || info.st_uid!=getuid() ||
        (info.st_mode & 077)!=0 || chdir(directory)!=0) return 65;
    FILE *input=fopen("command","rb");
    if (!input) return 65;
    char command[65537];size_t length=fread(command,1,sizeof command,input);
    int bad=ferror(input)||length==0||length>=sizeof command||memchr(command,0,length)!=NULL;
    fclose(input);if(bad)return 65;command[length]=0;
    if(access("cancel",F_OK)==0){printf("state=cancelled\nexit_code=130\n");return 0;}
    FILE *out=fopen("stdout","wb"),*err=fopen("stderr","wb");
    if(!out||!err){if(out)fclose(out);if(err)fclose(err);return 74;}
    int op[2],ep[2],ready[2];
    if(pipe(op)||pipe(ep)||pipe(ready)){fclose(out);fclose(err);return 71;}
    double start=wm_clock();if(start<0)return 71;
    signal(SIGTERM,wm_interrupt);signal(SIGINT,wm_interrupt);signal(SIGHUP,wm_interrupt);
    if(fcntl(op[0],F_SETFL,O_NONBLOCK)<0 || fcntl(ep[0],F_SETFL,O_NONBLOCK)<0 || fcntl(ready[0],F_SETFL,O_NONBLOCK)<0) return 71;
    pid_t child=fork();
    if(child<0)return 71;
    if(child==0){
        close(op[0]);close(ep[0]);close(ready[0]);
        signal(SIGTERM,SIG_DFL);signal(SIGINT,SIG_DFL);signal(SIGHUP,SIG_DFL);
        if(setpgid(0,0)!=0)_exit(126);
        if(dup2(op[1],STDOUT_FILENO)<0||dup2(ep[1],STDERR_FILENO)<0)_exit(126);
        close(op[1]);close(ep[1]);
        int nullfd=open("/dev/null",O_RDONLY);if(nullfd<0||dup2(nullfd,STDIN_FILENO)<0)_exit(126);close(nullfd);
        const char *home=getenv("HOME");if(!home||chdir(home)!=0)_exit(126);
        char ok='1';if(write(ready[1],&ok,1)!=1)_exit(126);close(ready[1]);
        execl("/bin/sh","sh","-lc",command,(char *)NULL);_exit(127);
    }
    close(op[1]);close(ep[1]);close(ready[1]);
    int group_owned=0,child_done=0,stopping=0,stdout_open=1,stderr_open=1;
    double stop_at=0;size_t out_used=0,err_used=0;
    const char *state="failed";int code=126;int ownership_lost=0;
    for(;;){
        double now=wm_clock();
        if(now<0){state="unavailable";code=74;stopping=1;now=stop_at>0?stop_at+1.0:start+duration;}
        if(!group_owned){char ok;ssize_t n=read(ready[0],&ok,1);if(n==1&&ok=='1')group_owned=1;}
        siginfo_t si;memset(&si,0,sizeof si);
        if(waitid(P_PID,(id_t)child,&si,WEXITED|WNOHANG|WNOWAIT)<0 && errno!=EINTR){state="unavailable";code=74;ownership_lost=1;break;}
        if(si.si_pid==child){child_done=1;if(!stopping)code=si.si_code==CLD_EXITED?si.si_status:128+si.si_status;}
        if(!stopping){
            if(wm_interrupted||access("cancel",F_OK)==0){state="cancelled";code=130;stopping=1;}
            else if(now-start>=duration){state="timed_out";code=124;stopping=1;}
            else if(child_done){state=code==0?"succeeded":"failed";stopping=1;}
        }
        if(stopping && stop_at==0){
            stop_at=now;
            /* Child may not yet have established a process group. In that case
             * its own unreaped PID is still ours; never use a guessed group. */
            if(kill(group_owned?-child:child,SIGTERM)<0 && errno!=ESRCH){state="unavailable";code=74;}
        }
        if(stdout_open)stdout_open=wm_drain(op[0],out,&out_used);
        if(stderr_open)stderr_open=wm_drain(ep[0],err,&err_used);
        if(stdout_open<0||stderr_open<0){state="unavailable";code=74;stopping=1;}
        if(stopping && now-stop_at>=1.0){
            if(kill(group_owned?-child:child,SIGKILL)<0 && errno!=ESRCH){state="unavailable";code=74;}
            break;
        }
        /* The process group is cleaned even after a successful shell exits;
         * intentional detachment from the group is outside this job contract. */
        struct pollfd pollers[2]={{stdout_open>0?op[0]:-1,POLLIN,0},{stderr_open>0?ep[0]:-1,POLLIN,0}};
        poll(pollers,2,50);
    }
    int status;
    if(!ownership_lost){
        double reap_start=wm_clock();pid_t waited=0;
        while(reap_start>=0){
            waited=waitpid(child,&status,WNOHANG);
            if(waited==child || (waited<0&&errno!=EINTR)) break;
            double now=wm_clock();if(now<0||now-reap_start>=1.0) break;
            poll(NULL,0,50);
        }
        if(waited!=child){state="unavailable";code=74;}
    }
    wm_drain(op[0],out,&out_used);wm_drain(ep[0],err,&err_used);
    close(op[0]);close(ep[0]);close(ready[0]);
    int write_failed=fclose(out)!=0;write_failed|=fclose(err)!=0;
    if(write_failed){state="unavailable";code=74;}
    printf("state=%s\nexit_code=%d\nstdout_limit=%d\nstderr_limit=%d\n",state,code,WM_OUTPUT_LIMIT,WM_OUTPUT_LIMIT);
    return strcmp(state,"unavailable")==0?74:0;
}
static int wizardry_monitor_worker_mode(int argc, const char *const argv[]) {
    return argc==4 && strcmp(argv[1],"--wizardry-monitor-worker")==0;
}
#endif
