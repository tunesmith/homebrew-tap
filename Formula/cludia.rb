class Cludia < Formula
  desc "Local, file-first workbench for explicit arguments"
  homepage "https://github.com/tunesmith/cludia"
  url "https://github.com/tunesmith/cludia/archive/refs/tags/v1.4.1.tar.gz"
  sha256 "ac1d7b79747d48d2d180e74482be0f1c7c55cdd8aeac1c839fd88719922fd4c2"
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
