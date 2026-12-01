class Dagim < Formula
  desc "Terminal editor for small, single-file DAGs"
  homepage "https://github.com/tunesmith/dagim"
  url "https://github.com/tunesmith/dagim/archive/refs/tags/v1.6.2.tar.gz"
  sha256 "0099f08019dd6f6fd274dc7b23641944545fe97954faf892c44317347a8e513e"
  license "GPL-3.0-or-later"

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args(
      ldflags: "-s -w -X main.version=v#{version}",
    ), "./cmd/dagim"
  end

  test do
    assert_match "dagim v#{version}", shell_output("#{bin}/dagim --version")

    (testpath/"example.dagim").write <<~EOS
      # dagim v1

      node first: First
    EOS

    assert_match "OK", shell_output("#{bin}/dagim --check example.dagim")

    ready = shell_output("#{bin}/dagim ready example.dagim --json")
    assert_match '"schema_version": 2', ready
    assert_match '"ok": true', ready
    assert_match '"id": "first"', ready

    system bin/"dagim", "complete", "example.dagim", "first"
    assert_match '"complete": true', shell_output("#{bin}/dagim show example.dagim first --json")

    assert_match '"id": "preserve_stable_ids"', shell_output("#{bin}/dagim guidance --json")

    (testpath/"other").write "node first: Another independent task\n"
    system bin/"dagim", "collection", "create", "daily"
    system bin/"dagim", "collection", "add", "daily", "example.dagim", "--as", "example"
    system bin/"dagim", "collection", "add", "daily", "other", "--as", "other"
    assert_match '"ref": "other:first"', shell_output("#{bin}/dagim ready daily --json")
    system bin/"dagim", "complete", "daily", "other:first"
    assert_match '"complete": true', shell_output("#{bin}/dagim show other first --json")
  end
end
