class Kestrel < Formula
  desc "Programming language with checked contracts, proofs, and a native backend"
  homepage "https://github.com/GeronimoCastano/kestrel"
  version "0.8.0"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/GeronimoCastano/kestrel/releases/download/v0.8.0/kestrel-aarch64-apple-darwin.tar.gz"
      sha256 "88f28fc0de867f21d3ee97954df3a14662162ce7ef35d0fa5094fc5df48719c7"
    end
    on_intel do
      url "https://github.com/GeronimoCastano/kestrel/releases/download/v0.8.0/kestrel-x86_64-apple-darwin.tar.gz"
      sha256 "23d2f79c6622a120651e0d7eed064c9934f4b63ac9f69f209869287d2f2abec1"
    end
  end

  on_linux do
    url "https://github.com/GeronimoCastano/kestrel/releases/download/v0.8.0/kestrel-x86_64-unknown-linux-gnu.tar.gz"
    sha256 "62f58ef4e0d91ddf1f20a2f8155ad68c17140ff2af25b5e7fd1b602727719999"

    # macOS supplies Clang with the Command Line Tools and LAPACK with Accelerate.
    depends_on "llvm"
    depends_on "openblas"
  end

  # Kestrel UI builds with CMake and links these libraries. Z3 decides the `smt` steps
  # in proofs.
  depends_on "cmake" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "freetype"
  depends_on "fribidi"
  depends_on "harfbuzz"
  depends_on "libunibreak"
  depends_on "sdl3"
  depends_on "sqlite"
  depends_on "z3"

  uses_from_macos "curl"

  # The native engine, its headers and the kui modules.
  resource "kestrel-ui" do
    url "https://github.com/GeronimoCastano/kestrel-ui/releases/download/v1.1.0/kestrel-ui-1.1.0.tar.gz"
    sha256 "dd692a06eb73dfe726e734e46505d6a5b0fc50be64ee256f155f7a3f0728a0d9"
  end

  def install
    # The wrapper names the KUI source tree and the Homebrew library directory so
    # import kui.app and kestrel build work without any shell configuration.
    libexec.install "kestrel"
    resource("kestrel-ui").stage do
      system "cmake", "-S", ".", "-B", "build", "-G", "Ninja",
        "-DCMAKE_BUILD_TYPE=Release", *std_cmake_args(install_prefix: libexec/"ui")
      system "cmake", "--build", "build", "--target", "kui"
      system "cmake", "--install", "build"
    end
    env = {
      KESTREL_LIBRARY_PATH: opt_libexec/"ui/share/kestrel-ui",
      LIBRARY_PATH:         [opt_libexec/"ui/lib", HOMEBREW_PREFIX/"lib"].join(":"),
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
    (testpath/"window.kes").write <<~KES
      import kui.app.{run, Ui}
      import kui.ui.{Node, text}
      class State { new() {} }
      function view(s : State, mut ui : Ui[State]) : Node or Error = text("Hello")
      run("Hello", 320, 180, State(), view)?
    KES
    ENV["KUI_HEADLESS"] = "1"
    ENV["KUI_HEADLESS_OFFSCREEN"] = "1"
    ENV["KUI_FRAMES"] = "2"
    ENV["KUI_SNAPSHOT"] = (testpath/"window.png").to_s
    system bin/"kestrel", "run", testpath/"window.kes"
    assert_path_exists testpath/"window.png"
  end
end
