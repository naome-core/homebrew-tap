cask "naonet" do
  arch arm: "aarch64", intel: "x86_64"
  os macos: "apple-darwin", linux: "unknown-linux-gnu"

  version "0.7.1"
  sha256 arm:          "f717e395de4f8c8667efdff3ee0fbfb64afe960de826a6bab4e4d6bf24ed9d52",
         intel:        "d1ffbdd5dd2a2f66a3dbf04c1c3d09176b7d93d5f6770f37ab1f4a36fb075cee",
         arm64_linux:  "f8d1c609a9702fa95b2191eb74dd9ff8ff34eb9e176c3c23eb318f0ac26c3baa",
         x86_64_linux: "37930910b9a1e1a2a7c27f414271252d77bf90f097f19c9569e4c6128c92daf3"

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
