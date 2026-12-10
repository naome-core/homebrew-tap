class NaomeProtocol < Formula
  desc "Store and exchange research evidence in local archives"
  homepage "https://github.com/naome-core/naome-protocol"
  url "https://github.com/naome-core/naome-protocol/releases/download/v0.1.14/naome-protocol-0.1.14.crate"
  sha256 "5d8800610fd7f62ed7ef1af06da43910dc381a4c811020740ff8bbc5dab2c13b"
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
