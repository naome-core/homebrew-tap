class NaomeProtocol < Formula
  desc "Store and exchange research evidence in local archives"
  homepage "https://github.com/naome-core/naome-protocol"
  url "https://github.com/naome-core/naome-protocol/releases/download/v0.1.15/naome-protocol-0.1.15.crate"
  sha256 "baa980f5f62fbbf12a85b8ff8bb9f9de5ae0239573cc240a3fc385bce7d8b0bd"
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

    system cli, "export", head, "exchange.json"
    system cli, "--db", "receiver.sqlite", "import", "exchange.json", "--expected-head", head
    system cli, "--db", "receiver.sqlite", "recover", head, descriptor, "received.txt", "--bytes", reading.size.to_s
    assert_equal reading.read, (testpath/"received.txt").read
  end
end
