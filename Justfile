# Beddu build recipes. Run `just` to list them.

set shell := ["bash", "-euo", "pipefail", "-c"]

out_dir := "dist"
output := out_dir / "beddu.sh"
notes := out_dir / "release-notes.md"
bash_bin := env("BASH_BIN", "bash")

[private]
default:
    @just --list

# Delete the build output
clean:
    @rm -rf {{ out_dir }}
    @printf '\033[32m✔︎\033[0m Clean up completed.\n'

# Build dist/beddu.sh from src/
build: clean
    #!/usr/bin/env bash
    set -euo pipefail
    # The C locale sorts "_symbols.sh" before "movements.sh", as the build order needs.
    export LC_ALL=C
    mkdir -p {{ out_dir }}
    {
        echo '#!/usr/bin/env bash'
        echo '# shellcheck disable=all'
        echo '#'
        echo '# beddu.sh - A lightweight bash framework for interactive scripts and pretty output'
        echo "# Version: $(git describe --tags --dirty)"
        echo '#'
        echo "# Copyright © $(date +%Y) Manuele Sarfatti"
        echo '# Licensed under the MIT license'
        echo '# See https://github.com/mjsarfatti/beddu'
        echo ''
        echo '# Do not load beddu two times'
        echo '[[ ${BEDDU_LOADED-} ]] && return'
        echo 'readonly BEDDU_LOADED=true'
        for file in src/*/*.sh; do
            echo ''
            grep -v '^\s*#\|^source \|^SCRIPT_DIR=\|^readonly BEDDU_.*_LOADED\|^\[\[ \${BEDDU_.*_LOADED-} \]\]' "$file" |
                sed '/^[[:space:]]*$/d' |
                sed 's/#[a-zA-Z0-9 ]*$//'
        done
    } > {{ output }}
    chmod +x {{ output }}
    printf '\033[32m✔︎\033[0m Build complete: \033[32m%s\033[0m\n' "{{ output }}"

# Build, then run the tests (set BASH_BIN to use a different bash)
test: build
    @echo ""
    @BASH_BIN="{{ bash_bin }}" "{{ bash_bin }}" test/run.sh

# Build, then run the interactive demo (it downloads a 12 MB file)
demo: build
    @./demo/demo.sh

# Bump the version (patch, minor, or major), then build, tag, push, and publish
release bump:
    #!/usr/bin/env bash
    set -euo pipefail
    fail() { printf '❗User Error: %s\n' "$1" >&2; exit 1; }

    [[ "{{ bump }}" =~ ^(patch|minor|major)$ ]] || fail "Use: just release patch|minor|major"
    [[ "$(git branch --show-current)" == "main" ]] || fail "Releases can only be made from the main branch"
    git diff-index --quiet HEAD -- || fail "Git working directory is not clean. Please commit or stash your changes first."

    last=$(git describe --tags --abbrev=0 2>/dev/null || echo "v0.0.0")
    IFS=. read -r major minor patch <<< "${last#v}"
    case "{{ bump }}" in
        patch) version="v$major.$minor.$((patch + 1))" ;;
        minor) version="v$major.$((minor + 1)).0" ;;
        major) version="v$((major + 1)).0.0" ;;
    esac
    printf '\nBumping {{ bump }} version from %s to %s\n' "$last" "$version"

    just build
    scripts/release-notes.sh "$last" "$version" > {{ notes }}
    printf '\n%s\n\n' "$(cat {{ notes }})"

    # "-i.bak" works with both GNU sed and BSD sed.
    sed -i.bak "s/# Version: .*/# Version: $version/" {{ output }}
    sed -i.bak -E "s/v[0-9]+\.[0-9]+\.[0-9]+/$version/" README.md
    rm -f {{ output }}.bak README.md.bak

    git add {{ output }} README.md
    git commit -m "Release $version"
    git tag -a "$version" -m "Release $version"
    echo ""
    git push --follow-tags
    echo ""
    gh release create "$version" --notes-file {{ notes }} --title "⚡ $version" "{{ output }}#beddu.sh"
    rm -f {{ notes }}
    printf '\n\033[32m✔︎\033[0m Release complete: \033[32m%s\033[0m\n' "$version"
