//
//  CheerCenterTestsModuleImports.swift
//  CheerCenterTests
//
//  Ensures CheerRulesKit is part of the test target link graph and documents that
//  test files using CheerRulesKit domain types must import CheerRulesKit directly.
//

import CheerRulesKit

enum CheerCenterTestsModuleImports {
    /// Touch a public CheerRulesKit symbol so the dependency stays linked in optimized builds.
    static let linkedRulesKit = PerformanceStatus.hit
}