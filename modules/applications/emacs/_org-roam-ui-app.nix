# org-roam-ui's web app with one fix: its bundled renderer (uniorg, 2022) renders every LaTeX
# fragment as inline math, so \[ ... \] and $$ ... $$ sit inside the paragraph. This copy renders
# those two as display math. Served through `org-roam-ui-app-build-dir`; the package is unchanged.
# The build fails if the patched code is not found exactly once (a new version changed it).
{ pkgs, orgRoamUi }:
pkgs.runCommand "org-roam-ui-app-display-math" { } ''
  src=$(echo ${orgRoamUi}/share/emacs/site-lisp/elpa/org-roam-ui-*/out)
  cp -r "$src" "$out"
  chmod -R u+w "$out"
  patched=0
  for f in "$out"/_next/static/chunks/*.js; do
    if grep -q 'case"latex-fragment":return u(l,"span.math.math-inline",{},l.contents.trim());' "$f"; then
      substituteInPlace "$f" --replace-fail \
        'case"latex-fragment":return u(l,"span.math.math-inline",{},l.contents.trim());' \
        'case"latex-fragment":{const kitDisplay=l.value.startsWith("\\[")||l.value.startsWith("$$");return u(l,kitDisplay?"div.math.math-display":"span.math.math-inline",{},l.contents.trim())}'
      patched=$((patched + 1))
    fi
  done
  if [ "$patched" -ne 1 ]; then
    echo "org-roam-ui display-math patch matched $patched files, expected 1" >&2
    exit 1
  fi
''
