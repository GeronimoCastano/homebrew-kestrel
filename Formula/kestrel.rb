class Kestrel < Formula
  desc "Programming language with checked contracts, proofs, and a native backend"
  homepage "https://github.com/GeronimoCastano/kestrel"
  version "0.9.0"
  license "MIT"
  revision 1

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/GeronimoCastano/kestrel/releases/download/v0.9.0/kestrel-aarch64-apple-darwin.tar.gz"
      sha256 "e8e4345d9d1a61bb41bfdebd27314f3bec1eebbd7c21da37f6987f4b8db5e5e0"
    end
    on_intel do
      url "https://github.com/GeronimoCastano/kestrel/releases/download/v0.9.0/kestrel-x86_64-apple-darwin.tar.gz"
      sha256 "9417d06f491d05f201a19091dc58a6871194ad2c763a4095d4e3c7e9ce9ba8c4"
    end
  end

  on_linux do
    url "https://github.com/GeronimoCastano/kestrel/releases/download/v0.9.0/kestrel-x86_64-unknown-linux-gnu.tar.gz"
    sha256 "51f32604fa7998b53d5f25d8f60ef56cb59748e1e42dc2d851174275a56b12d4"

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
    url "https://github.com/GeronimoCastano/kestrel-ui/releases/download/v1.3.0/kestrel-ui-1.3.0.tar.gz"
    sha256 "dcc214edb851e4f1ecac4fa7b02893e7764a53215530f0622350ca26e04ba658"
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
