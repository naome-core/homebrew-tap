class NaomeProtocol < Formula
  desc "Store and exchange research evidence in local archives"
  homepage "https://github.com/naome-core/naome-protocol"
  url "https://github.com/naome-core/naome-protocol/releases/download/v0.1.18/naome-protocol-0.1.18.crate"
  sha256 "1a04bdd569bf0437714ad0a5f238db09f348aa08e84b35083d12596f42112871"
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
    if version.to_s == "0.1.18"
      descriptor = JSON.parse(shell_output("#{cli} capture reading.txt text/plain"))
      head = JSON.parse(shell_output("#{cli} snapshot readback --root #{descriptor}"))
      system cli, "extract", head, "exchange.nao"
      system cli, "--db", "exchange.nao", "open", head
      system cli, "--db", "receiver.nao", "merge", "exchange.nao", "--expected-head", head
      system cli, "--db", "receiver.nao", "recover", head, descriptor, "received.txt", "--bytes", reading.size.to_s
    else
      run = lambda do |args|
        reply = JSON.parse(shell_output("#{cli} --full-ids #{args}"))
        assert_equal "complete", reply.fetch("status")
        reply.fetch("data")
      end

      descriptor = run.call("capture file reading.txt text/plain")
      head = run.call("snapshot readback --root #{descriptor}")
      assert_equal head, run.call("extract #{head} exchange.nao").fetch("head")
      assert_equal head, run.call("--db exchange.nao open #{head}").fetch("head")
      imported = run.call("--db receiver.nao merge --source exchange.nao #{head}")
      assert_equal [head], imported.map { |report| report.fetch("head") }
      recover = "--db receiver.nao recover file #{head} #{descriptor} received.txt --bytes #{reading.size}"
      assert_equal reading.size, run.call(recover)
    end
    assert_equal reading.read, (testpath/"received.txt").read
  end
end
