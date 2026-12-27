class Unjam < Formula
  desc "Scan with any network printer and see its ink"
  homepage "https://github.com/GeronimoCastano/unjam"
  version "0.1.0"
  license "MIT"

  on_macos do
    url "https://github.com/GeronimoCastano/unjam/releases/download/v0.1.0/unjam-0.1.0-macos.zip"
    sha256 "f10c8caf41a881231fdd3212e75580db15f644d9007b1355a34dfb6dfde49183"
  end

  on_linux do
    depends_on arch: :x86_64
    url "https://github.com/GeronimoCastano/unjam/releases/download/v0.1.0/unjam-0.1.0-linux-x86_64.tar.gz"
    sha256 "f23dc09b5e7d70bb079d49742efa46df19ec6d3dadce153b0ed8d82fca25ed77"
  end

  livecheck do
    url :stable
    strategy :github_latest
  end

  def install
    if OS.mac?
      (prefix/"Unjam.app").install Dir["*"]
      bin.write_exec_script prefix/"Unjam.app/Contents/MacOS/unjam"
    else
      libexec.install Dir["*"]
      bin.write_exec_script libexec/"unjam"
    end
  end

  def caveats
    on_macos do
      <<~EOS
        Start it with `unjam`, or add it to your Applications folder:
          ln -s #{opt_prefix}/Unjam.app /Applications/Unjam.app
      EOS
    end
  end

  test do
    assert_match "find_printers", shell_output("#{bin}/unjam --tools")
  end
end
