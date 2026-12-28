class NaomeProtocol < Formula
  desc "Store and exchange research evidence in local archives"
  homepage "https://github.com/naome-core/naome-protocol"
  url "https://github.com/naome-core/naome-protocol/releases/download/v0.1.17/naome-protocol-0.1.17.crate"
  sha256 "ef252eecc1b902b108c6b2d91b27ba72fc1de49de8e749983739544016008597"
  license "MIT"

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    cli = bin/"nao"
    assert_equal "nao #{version}", shell_output("#{cli} --version").strip

    reading = testpath/"reading.txt"
    reading.write("instrument readback\n")
    descriptor = JSON.parse(shell_output("#{cli} capture reading.txt text/plain"))
    head = JSON.parse(shell_output("#{cli} snapshot readback --root #{descriptor}"))

    if version.to_s == "0.1.17"
      system cli, "export", head, "exchange.json"
      system cli, "--db", "receiver.nao", "import", "exchange.json", "--expected-head", head
    else
      system cli, "extract", head, "exchange.nao"
      system cli, "--db", "exchange.nao", "open", head
      system cli, "--db", "receiver.nao", "merge", "exchange.nao", "--expected-head", head
    end
    system cli, "--db", "receiver.nao", "recover", head, descriptor, "received.txt", "--bytes", reading.size.to_s
    assert_equal reading.read, (testpath/"received.txt").read
  end
end
