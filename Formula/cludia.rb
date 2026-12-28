class Cludia < Formula
  desc "Local, file-first workbench for explicit arguments"
  homepage "https://github.com/tunesmith/cludia"
  url "https://github.com/tunesmith/cludia/archive/refs/tags/v1.4.0.tar.gz"
  sha256 "dae907255dcda65ddbb24c956559ba202ab4c6133b444c8187a4b263123656df"
  license "GPL-3.0-or-later"

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args(
      ldflags: "-s -w -X main.version=v#{version}",
    ), "./cmd/cludia"
  end

  test do
    assert_match "cludia v#{version}", shell_output("#{bin}/cludia --version")

    system bin/"cludia", "init", "case.arg",
           "--title", "Formula Test", "--text", "The archive holds four letters."
    system bin/"cludia", "add", "case.arg", "--text", "The archive holds two maps."

    validation = shell_output("#{bin}/cludia validate --json case.arg")
    assert_match '"schema_version": 2', validation
    assert_match '"profile": "cludia"', validation
    assert_match '"ok": true', validation

    system bin/"cludia", "derive", "case.arg",
           "--source", "P1", "--source", "P2",
           "--target-text", "The archive holds both letters and maps."
    system bin/"cludia", "derive", "case.arg",
           "--source", "P1", "--allow-single-source",
           "--target-text", "The archive holds at least three letters."

    graph = JSON.parse(shell_output("#{bin}/cludia list --json case.arg"))
    assert_equal 3, graph.fetch("schema_version")
    refute graph.key?("direct_supports")
    assert_equal 2, graph.fetch("junctors").length
    assert_equal ["P1"], graph.fetch("junctors").last.fetch("sources")
    assert_equal "J2", graph.fetch("junctors").last.fetch("id")

    evaluation = shell_output("#{bin}/cludia evaluate --json case.arg")
    assert_match '"schema_version": 1', evaluation
    assert_match '"mode": "grounded"', evaluation
    assert_match '"id": "L1"', evaluation
    assert_match '"effective_truth": "T"', evaluation
  end
end
