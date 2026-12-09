#!/usr/bin/env bash
set -euo pipefail

base_sha=${1:?Pass the commit with the previous Cask}
cask=Casks/naonet.rb
package=naome-core/tap/naonet
scratch=$(mktemp -d)
cp "$cask" "$scratch/candidate.rb"
trap 'cp "$scratch/candidate.rb" "$cask"; rm -rf "$scratch"' EXIT

version_of() {
  sed -En 's/^  version "([0-9.]+)"$/\1/p' "$1"
}

check_binary() {
  local bin
  bin="$(brew --prefix)/bin/naonet"
  test "$("$bin" --version)" = "naonet $1"
}

candidate=$(version_of "$cask")
test -n "$candidate"
brew install --cask "$package"
check_binary "$candidate"
"$(brew --prefix)/bin/naonet" describe login >/dev/null
brew uninstall --cask "$package"

if git cat-file -e "$base_sha:$cask" 2>/dev/null; then
  git show "$base_sha:$cask" > "$scratch/previous.rb"
fi
if [[ -f "$scratch/previous.rb" ]] && [[ $(version_of "$scratch/previous.rb") != "$candidate" ]]; then
  cp "$scratch/previous.rb" "$cask"
else
  # The first cask release has no earlier public cask to install.
  cat > "$scratch/naonet" <<'STUB'
#!/usr/bin/env sh
echo 'naonet 0.0.0'
STUB
  chmod +x "$scratch/naonet"
  tar -czf "$scratch/naonet.tar.gz" -C "$scratch" naonet
  checksum=$(shasum -a 256 "$scratch/naonet.tar.gz" | cut -d ' ' -f1)
  cat > "$cask" <<RUBY
cask "naonet" do
  version "0.0.0"
  sha256 "$checksum"

  url "file://$scratch/naonet.tar.gz"
  name "NAOME Network CLI"
  desc "Fixture for the first naonet Homebrew upgrade test"
  homepage "https://naome.net/"

  binary "naonet"
end
RUBY
fi
previous=$(version_of "$cask")
test -n "$previous"
brew install --cask "$package"
check_binary "$previous"
cp "$scratch/candidate.rb" "$cask"
brew upgrade --cask "$package"
check_binary "$candidate"
"$(brew --prefix)/bin/naonet" describe login >/dev/null
