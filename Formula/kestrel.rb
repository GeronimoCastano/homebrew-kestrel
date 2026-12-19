class Kestrel < Formula
  desc "Programming language with checked contracts, proofs, and a native backend"
  homepage "https://github.com/GeronimoCastano/kestrel"
  version "0.7.0"
  license "MIT"

  # KUI ships the native engine, its headers and the kui modules beside the compiler.
  depends_on "GeronimoCastano/kestrel/kestrel-ui"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/GeronimoCastano/kestrel/releases/download/v0.7.0/kestrel-aarch64-apple-darwin.tar.gz"
      sha256 "fe70fedebcecb36e324519534cecb6d0449e9dad316441a80cd39d4c86ec7f81"
    end
    on_intel do
      url "https://github.com/GeronimoCastano/kestrel/releases/download/v0.7.0/kestrel-x86_64-apple-darwin.tar.gz"
      sha256 "21e9428a62aeaa7de262790605d53902aec36b77456e642d6ca7f4ded674e066"
    end
  end

  on_linux do
    url "https://github.com/GeronimoCastano/kestrel/releases/download/v0.7.0/kestrel-x86_64-unknown-linux-gnu.tar.gz"
    sha256 "35f8a8a8364d7d70574061542c2266ba09b7de3001153f545092bd5d3f0fa2a5"

    # macOS supplies Clang with the Command Line Tools and LAPACK with Accelerate.
    depends_on "llvm"
    depends_on "openblas"
  end

  # Z3 decides the `smt` steps in proofs.
  depends_on "z3"

  def install
    # The wrapper names the KUI source tree and the Homebrew library directory so
    # import kui.app and kestrel build work without any shell configuration.
    libexec.install "kestrel"
    env = {
      KESTREL_LIBRARY_PATH: Formula["kestrel-ui"].opt_prefix/"share/kestrel-ui",
      LIBRARY_PATH: [Formula["kestrel-ui"].opt_lib, HOMEBREW_PREFIX/"lib"].join(":")
    }
    if OS.linux?
      env[:KESTREL_CC] = Formula["llvm"].opt_bin/"clang"
      env[:KESTREL_LAPACK] = Formula["openblas"].opt_lib/shared_library("libopenblas")
    end
    (bin/"kestrel").write_env_script libexec/"kestrel", **env

    generate_completions_from_executable(bin/"kestrel", "completions", shells: [:bash, :zsh, :fish])
  end

  test do
    assert_match "kestrel #{version}", shell_output("#{bin}/kestrel --version")
    (testpath/"hello.kes").write 'print("Hello, Kestrel!")'
    assert_equal "Hello, Kestrel!", shell_output("#{bin}/kestrel run #{testpath}/hello.kes").strip
    (testpath/"batteries.kes").write <<~KES
      import std.numeric.linalg
      let A := Tensor([2.0, 1.0, 1.0, 3.0], shape = (2, 2))
      print((A @ linalg.inverse(A) - Tensor([1.0, 0.0, 0.0, 1.0], shape = (2, 2))).norm() < 1e-12)
      theorem positive(n : Int) : n > 0 requires h : n >= 1 {smt}
    KES
    assert_equal "true", shell_output("#{bin}/kestrel run #{testpath}/batteries.kes").strip
  end
end
