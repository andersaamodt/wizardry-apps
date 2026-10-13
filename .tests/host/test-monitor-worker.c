/* The complete worker with fake process, clock, pipe and signal syscalls. */
#include <assert.h>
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
static int scenario,tick,nextfd=100,owned,kills,reaped,forks,last;
static pid_t fake_fork(void){forks++;return 4242;}
static int fake_pipe(int fd[2]){fd[0]=nextfd++;fd[1]=nextfd++;return 0;}
static int fake_close(int fd){(void)fd;return 0;}
static int fake_fcntl(int fd,int cmd,...){(void)fd;(void)cmd;return 0;}
static int fake_clock(clockid_t c,struct timespec *t){(void)c;tick++;if(scenario==7&&tick>2)return -1;t->tv_sec=tick/10;t->tv_nsec=(tick%10)*100000000;return 0;}
static ssize_t fake_read(int fd,void *buf,size_t n){if(fd==104){if(!owned){*(char *)buf='1';owned=1;return 1;}}else if(scenario==5){memset(buf,'x',n);return (ssize_t)n;}errno=EAGAIN;return -1;}
static int fake_access(const char *p,int m){(void)p;(void)m;return scenario==2&&tick>2?0:-1;}
static int fake_waitid(idtype_t t,id_t id,siginfo_t *si,int flags){assert(t==P_PID&&id==4242&&(flags&WNOWAIT)&&!reaped);if(scenario==4){errno=ECHILD;return -1;}if((scenario==0||scenario==1||scenario==5)&&tick>2){si->si_pid=4242;si->si_code=CLD_EXITED;si->si_status=scenario==1?7:0;}return 0;}
static int fake_kill(pid_t pid,int sig){assert(!reaped&&owned&&pid==-4242);assert(sig==SIGTERM||sig==SIGKILL);kills++;last=sig;if(scenario==6){errno=EPERM;return -1;}return 0;}
static pid_t fake_waitpid(pid_t pid,int *status,int flags){assert(pid==4242&&flags==WNOHANG&&last==SIGKILL);if(scenario==6)return 0;*status=0;reaped=1;return pid;}
static int fake_poll(struct pollfd *p,nfds_t n,int ms){(void)p;assert((n==2||n==0)&&ms<=50);return 0;}
static void (*fake_signal(int sig,void (*handler)(int)))(int){(void)sig;return handler;}
#define fork fake_fork
#define pipe fake_pipe
#define close fake_close
#define fcntl fake_fcntl
#define clock_gettime fake_clock
#define read fake_read
#define access fake_access
#define waitid fake_waitid
#define kill fake_kill
#define waitpid fake_waitpid
#define poll fake_poll
#define signal fake_signal
#include "../../apps/.host/shared/monitor-worker.h"
int main(int argc,char *argv[]){assert(argc==3);scenario=atoi(argv[2]);int rc=wizardry_monitor_worker(argv[1],"1");assert(forks==1);if(scenario==4){assert(rc==74&&kills==0&&!reaped);}else if(scenario==6){assert(rc==74&&kills==2&&!reaped&&tick<100);}else if(scenario==7){assert(rc==74&&kills==2&&tick<100);}else{assert(rc==0&&kills==2&&reaped);}struct stat s;assert(stat("stdout",&s)==0&&s.st_size<=WM_OUTPUT_LIMIT);if(scenario==5)assert(s.st_size==WM_OUTPUT_LIMIT);const char *a[]={"host","--wizardry-monitor-worker","x","1"};assert(wizardry_monitor_worker_mode(4,a));return 0;}
