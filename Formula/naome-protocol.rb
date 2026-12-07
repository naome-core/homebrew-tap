class NaomeProtocol < Formula
  desc "Store and exchange research evidence in local archives"
  homepage "https://github.com/naome-core/naome-protocol"
  url "https://github.com/naome-core/naome-protocol/releases/download/v0.1.13/naome-protocol-0.1.13.crate"
  sha256 "eebe5c04bd201161922660f67fe6545b8a4077fecef9a2be49c203ad6141beeb"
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
