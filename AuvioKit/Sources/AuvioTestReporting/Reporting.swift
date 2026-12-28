// AuvioTests links Perception's inlinable diagnostics independently of its app host.
// Keeping this import in a separate product lets Package.swift select the dependency
// for the active compiler without linking the app's own modules into XCTest twice.
import IssueReporting
