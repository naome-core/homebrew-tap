cask "naonet" do
  arch arm: "aarch64", intel: "x86_64"
  os macos: "apple-darwin", linux: "unknown-linux-gnu"

  version "0.6.2"
  sha256 arm:          "7e4ff64cafbadc74f52e1d4271632a7dbed930204606655e5f73bebe255f9389",
         intel:        "b1e2dc77f1d59488327c254810f5265048b7e0a26b6dabec9b2cec5493dcac15",
         arm64_linux:  "9c0758347afce81c8faf9737723f8b358145f2e3caad87d5ba95f61226c2f461",
         x86_64_linux: "898bc868106714b78c71d7ef4122e638c1e425b40e2f088855253ba5ee5ac64d"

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
