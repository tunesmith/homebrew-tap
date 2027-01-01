class Cludia < Formula
  desc "Local, file-first workbench for explicit arguments"
  homepage "https://github.com/tunesmith/cludia"
  url "https://github.com/tunesmith/cludia/archive/refs/tags/v1.6.0.tar.gz"
  sha256 "cb28b3a2fc03b9060176d7b78e4de66cf47ebbf2e3f9000d442f9f6ed4c4d35e"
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

    evaluation = JSON.parse(shell_output("#{bin}/cludia evaluate --json case.arg")).fetch("evaluation")
    assert_equal 2, evaluation.fetch("schema_version")
    assert_equal "grounded", evaluation.fetch("mode")
    lemma = evaluation.fetch("statements").find { |statement| statement.fetch("id") == "L1" }
    assert_equal "T", lemma.fetch("effective_truth")
    assert_equal "independent", evaluation.fetch("junctors").first.fetch("status")

    system bin/"cludia", "undercut", "case.arg", "J2", "--text", "The inventory is outdated."
    system bin/"cludia", "add", "case.arg", "--text", "The archive has since moved."
    system bin/"cludia", "derive", "case.arg", "--source", "P3", "--allow-single-source", "--target", "CP1"
    system bin/"cludia", "counterpoint", "case.arg", "CP1", "--text", "The inventory was revised after the move."
    root = JSON.parse(shell_output("#{bin}/cludia root --json case.arg L2"))
    assert root.fetch("exportable")
    assert_equal 2, root.dig("document", "defeats").length
    assert_equal 2, root.dig("document", "junctors").length
  end
end
