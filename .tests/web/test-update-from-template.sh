#!/bin/sh
test_root=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
while [ ! -f "$test_root/spells/.imps/test/test-bootstrap" ] && [ "$test_root" != "/" ]; do
  test_root=$(dirname "$test_root")
done
. "$test_root/spells/.imps/test/test-bootstrap"

test_help() {
  run_spell spells/web/update-from-template --help
  assert_success
  assert_output_contains "Usage:"
  assert_output_contains "update-from-template"
}

test_updates_from_template() {
  skip-if-compiled || return $?
  
  # Set up test environment
  test_web_root=$(temp-dir web-wizardry-test)
  export WEB_WIZARDRY_ROOT="$test_web_root"
  
  # Create a test site from demo template
  WIZARDRY_DIR="$ROOT_DIR" run_spell spells/web/create-from-template mytestsite demo
  assert_success
  
  # Modify a template file to simulate customization
  echo "<!-- CUSTOMIZATION -->" >> "$test_web_root/mytestsite/site/pages/index.md"
  mkdir -p "$test_web_root/mytestsite/scripts"
  printf '%s\n' '#!/bin/sh' 'echo managed build' > "$test_web_root/mytestsite/scripts/deployments-build"
  chmod +x "$test_web_root/mytestsite/scripts/deployments-build"
  
  # Verify customization exists
  grep -q "CUSTOMIZATION" "$test_web_root/mytestsite/site/pages/index.md" || {
    TEST_FAILURE_REASON="customization marker not found before update"
    return 1
  }
  
  # Update from template with --force flag
  WIZARDRY_DIR="$ROOT_DIR" run_spell spells/web/update-from-template mytestsite --force
  assert_success
  
  # Verify customization was overwritten (file should be back to original)
  if grep -q "CUSTOMIZATION" "$test_web_root/mytestsite/site/pages/index.md"; then
    TEST_FAILURE_REASON="customization still present after update (should be overwritten)"
    return 1
  fi
  
  # Verify template files exist
  [ -f "$test_web_root/mytestsite/site/pages/index.md" ] || {
    TEST_FAILURE_REASON="index.md not found after update"
    return 1
  }
  
  # Verify site.conf is preserved
  [ -f "$test_web_root/mytestsite/site.conf" ] || {
    TEST_FAILURE_REASON="site.conf not preserved"
    return 1
  }
  [ -x "$test_web_root/mytestsite/scripts/deployments-build" ] || {
    TEST_FAILURE_REASON="site-specific deployments-build was not preserved"
    return 1
  }
  [ -d "$test_web_root/mytestsite/site/static/themes" ] || {
    TEST_FAILURE_REASON="shared themes were not copied into the refreshed site"
    return 1
  }
  [ ! -L "$test_web_root/mytestsite/site/static/themes" ] || {
    TEST_FAILURE_REASON="shared themes must not become a machine-local symlink"
    return 1
  }
  
  # Cleanup
  rm -rf "$test_web_root"
}

test_preserves_uploads() {
  skip-if-compiled || return $?
  
  # Set up test environment
  test_web_root=$(temp-dir web-wizardry-test)
  export WEB_WIZARDRY_ROOT="$test_web_root"
  
  # Create a test site
  WIZARDRY_DIR="$ROOT_DIR" run_spell spells/web/create-from-template mytestsite demo
  assert_success
  
  # Add a file to uploads
  echo "test upload content" > "$test_web_root/mytestsite/site/uploads/test-file.txt"
  
  # Update from template
  WIZARDRY_DIR="$ROOT_DIR" run_spell spells/web/update-from-template mytestsite --force
  assert_success
  
  # Verify upload is still there
  [ -f "$test_web_root/mytestsite/site/uploads/test-file.txt" ] || {
    TEST_FAILURE_REASON="uploads not preserved"
    return 1
  }
  
  # Cleanup
  rm -rf "$test_web_root"
}

test_updates_dotted_site_name() {
  skip-if-compiled || return $?

  test_web_root=$(temp-dir web-wizardry-test)
  export WEB_WIZARDRY_ROOT="$test_web_root"

  WIZARDRY_DIR="$ROOT_DIR" run_spell spells/web/create-from-template mytestsite demo
  assert_success
  mv "$test_web_root/mytestsite" "$test_web_root/desk.example.com"
  echo "<!-- CUSTOMIZATION -->" >> "$test_web_root/desk.example.com/site/pages/index.md"

  WIZARDRY_DIR="$ROOT_DIR" run_spell spells/web/update-from-template desk.example.com --force
  assert_success
  if grep -q "CUSTOMIZATION" "$test_web_root/desk.example.com/site/pages/index.md"; then
    TEST_FAILURE_REASON="dotted site name was not refreshed from its template"
    return 1
  fi

  rm -rf "$test_web_root"
}

test_fails_for_nonexistent_site() {
  skip-if-compiled || return $?
  
  # Set up test environment
  test_web_root=$(temp-dir web-wizardry-test)
  export WEB_WIZARDRY_ROOT="$test_web_root"
  
  # Try to update a nonexistent site
  WIZARDRY_DIR="$ROOT_DIR" run_spell spells/web/update-from-template nonexistent --force
  assert_failure
  assert_output_contains "not found"
  
  # Cleanup
  rm -rf "$test_web_root"
}

test_update_uses_web_template_directory() {
  skip-if-compiled || return $?

  test_web_root=$(temp-dir web-wizardry-test)
  fake_wizardry_root=$(temp-dir wizardry-template-root)
  template_root="$fake_wizardry_root/web/minimal"

  mkdir -p "$template_root/pages" "$template_root/static"
  cat > "$template_root/pages/index.md" <<'EOF'
# from template v1
EOF
  cat > "$template_root/static/style.css" <<'EOF'
body { margin: 0; }
EOF

  WIZARDRY_DIR="$fake_wizardry_root" WEB_WIZARDRY_ROOT="$test_web_root" \
    run_spell spells/web/create-from-template minisite minimal
  assert_success

  # Customize file, then change template and verify update restores template content.
  echo "custom line" >> "$test_web_root/minisite/site/pages/index.md"
  cat > "$template_root/pages/index.md" <<'EOF'
# from template v2
EOF

  WIZARDRY_DIR="$fake_wizardry_root" WEB_WIZARDRY_ROOT="$test_web_root" \
    run_spell spells/web/update-from-template minisite --force
  assert_success

  if grep -q "custom line" "$test_web_root/minisite/site/pages/index.md"; then
    TEST_FAILURE_REASON="update-from-template did not overwrite from web template"
    rm -rf "$test_web_root" "$fake_wizardry_root"
    return 1
  fi

  if ! grep -q "from template v2" "$test_web_root/minisite/site/pages/index.md"; then
    TEST_FAILURE_REASON="updated template content not copied from web"
    rm -rf "$test_web_root" "$fake_wizardry_root"
    return 1
  fi
  [ ! -f "$test_web_root/minisite/wizardry-server-requirements.conf" ] || {
    TEST_FAILURE_REASON="requirements file should not exist when template does not define one"
    rm -rf "$test_web_root" "$fake_wizardry_root"
    return 1
  }

  rm -rf "$test_web_root" "$fake_wizardry_root"
}

test_update_refreshes_requirements_file() {
  skip-if-compiled || return $?

  test_web_root=$(temp-dir web-wizardry-test)
  fake_wizardry_root=$(temp-dir wizardry-template-root)
  template_root="$fake_wizardry_root/web/minimal"

  mkdir -p "$template_root/pages" "$template_root/static"
  cat > "$template_root/pages/index.md" <<'EOF'
# from template
EOF
  cat > "$template_root/static/style.css" <<'EOF'
body { margin: 0; }
EOF
  cat > "$template_root/wizardry-server-requirements.conf" <<'EOF'
nostril=required
EOF

  WIZARDRY_DIR="$fake_wizardry_root" WEB_WIZARDRY_ROOT="$test_web_root" \
    run_spell spells/web/create-from-template minisite minimal
  assert_success

  printf '%s\n' 'old=requirement' > "$test_web_root/minisite/wizardry-server-requirements.conf"

  WIZARDRY_DIR="$fake_wizardry_root" WEB_WIZARDRY_ROOT="$test_web_root" \
    run_spell spells/web/update-from-template minisite --force
  assert_success

  if ! grep -q '^nostril=required$' "$test_web_root/minisite/wizardry-server-requirements.conf"; then
    TEST_FAILURE_REASON="requirements file not refreshed from template"
    rm -rf "$test_web_root" "$fake_wizardry_root"
    return 1
  fi

  rm -rf "$test_web_root" "$fake_wizardry_root"
}

test_rejects_template_path_traversal() {
  skip-if-compiled || return $?

  test_web_root=$(temp-dir web-wizardry-test)
  fake_wizardry_root=$(temp-dir wizardry-template-root)
  site_dir="$test_web_root/minisite"

  mkdir -p "$fake_wizardry_root/web" "$fake_wizardry_root/outside-template/pages"
  printf '# outside template\n' > "$fake_wizardry_root/outside-template/pages/index.md"
  mkdir -p "$site_dir/site/pages" "$site_dir/site/static" "$site_dir/cgi"
  printf '# original\n' > "$site_dir/site/pages/index.md"
  cat > "$site_dir/site.conf" <<'EOF'
site-name=minisite
site-user=
template=../outside-template
port=8080
domain=localhost
https=false
EOF

  WIZARDRY_DIR="$fake_wizardry_root" WEB_WIZARDRY_ROOT="$test_web_root" \
    run_spell spells/web/update-from-template minisite --force
  assert_status 2 || {
    rm -rf "$test_web_root" "$fake_wizardry_root"
    return 1
  }

  if ! grep -q '# original' "$site_dir/site/pages/index.md"; then
    TEST_FAILURE_REASON="update-from-template used template path outside WIZARDRY_DIR/web"
    rm -rf "$test_web_root" "$fake_wizardry_root"
    return 1
  fi

  rm -rf "$test_web_root" "$fake_wizardry_root"
}

test_update_skips_posts_mount_from_template() {
  skip-if-compiled || return $?

  test_web_root=$(temp-dir web-wizardry-test)
  fake_wizardry_root=$(temp-dir wizardry-template-root)
  template_root="$fake_wizardry_root/web/blog"

  mkdir -p "$template_root/site/pages" "$template_root/site/static"
  printf '# template index\n' > "$template_root/site/pages/index.md"
  printf 'body { margin: 0; }\n' > "$template_root/site/static/style.css"
  ln -s "$fake_wizardry_root/missing-posts" "$template_root/site/pages/posts"

  mkdir -p "$test_web_root/minisite/site/pages" "$test_web_root/minisite/site/static" "$test_web_root/minisite/site/uploads"
  cat > "$test_web_root/minisite/site.conf" <<'EOF'
site-name=minisite
site-user=
template=blog
port=8080
domain=localhost
https=false
EOF

  WIZARDRY_DIR="$fake_wizardry_root" WEB_WIZARDRY_ROOT="$test_web_root" \
    run_spell spells/web/update-from-template minisite --force
  assert_success

  [ -f "$test_web_root/minisite/site/pages/index.md" ] || {
    TEST_FAILURE_REASON="update-from-template did not copy page content when posts mount was present"
    rm -rf "$test_web_root" "$fake_wizardry_root"
    return 1
  }

  [ ! -e "$test_web_root/minisite/site/pages/posts" ] || {
    TEST_FAILURE_REASON="update-from-template should skip template-owned posts mount entries"
    rm -rf "$test_web_root" "$fake_wizardry_root"
    return 1
  }

  rm -rf "$test_web_root" "$fake_wizardry_root"
}

run_test_case "update-from-template shows help" test_help
run_test_case "update-from-template updates files from template" test_updates_from_template
run_test_case "update-from-template preserves uploads" test_preserves_uploads
run_test_case "update-from-template accepts dotted site names" test_updates_dotted_site_name
run_test_case "update-from-template fails for nonexistent site" test_fails_for_nonexistent_site
run_test_case "update-from-template resolves templates from web" test_update_uses_web_template_directory
run_test_case "update-from-template refreshes requirements file" test_update_refreshes_requirements_file
run_test_case "update-from-template skips template posts mounts" test_update_skips_posts_mount_from_template
run_test_case "update-from-template rejects template path traversal" test_rejects_template_path_traversal

finish_tests
