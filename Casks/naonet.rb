cask "naonet" do
  arch arm: "aarch64", intel: "x86_64"
  os macos: "apple-darwin", linux: "unknown-linux-gnu"

  version "0.7.0"
  sha256 arm:          "395491825f10cfd9b4f65f32fd4c947507e7a995d6e627655c424b1b5202e296",
         intel:        "e9be7bff7168cf9d2cc5bded9e967c86b68165d4451c4f802dcbb1509b64a76d",
         arm64_linux:  "1a3cd3efee9acdb313e74bed1c1f2700f924ada598af242959bb0937df39d088",
         x86_64_linux: "7ed6d38a2826b05eac73088373126aade90797bdf365726123aec5dd36c9bb70"

  url "https://storage.googleapis.com/naome-network-cli-downloads/download/v#{version}/naonet-#{arch}-#{os}.tar.gz"
  name "NAOME Network CLI"
  desc "Submit research claims and retrieve results from NAOME Network"
  homepage "https://naome.net/"

  binary "naonet"
  on_macos do
    caveats <<~EOS
      The macOS binary is not yet notarized. If macOS blocks the first launch,
      see Apple's instructions for approving naonet in Privacy & Security:
        https://support.apple.com/en-us/102445
    EOS
  end
end
