//
//  BrandAppearance.swift
//  CheerCenter
//
//  UIKit appearance proxies aligned with CHEERCENTER tokens.
//

import SwiftUI
import UIKit

enum BrandAppearance {
    static func configure() {
        let paper = UIColor(BrandTheme.ColorToken.paper)
        let ink = UIColor(BrandTheme.ColorToken.ink)
        let crimson = UIColor(BrandTheme.ColorToken.deepCrimson)
        let card = UIColor(named: "CardBackgroundColor") ?? .white

        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = paper
        nav.titleTextAttributes = [.foregroundColor: ink]
        nav.largeTitleTextAttributes = [.foregroundColor: ink]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().tintColor = UIColor(BrandIconColor.token)

        let tab = UITabBarAppearance()
        tab.configureWithOpaqueBackground()
        tab.backgroundColor = card
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab
        UITabBar.appearance().tintColor = crimson
        UITabBar.appearance().unselectedItemTintColor = UIColor(BrandTheme.ColorToken.mute)

        UISwitch.appearance().onTintColor = crimson
        UIProgressView.appearance().tintColor = crimson
        UITableView.appearance().backgroundColor = paper
        UICollectionView.appearance().backgroundColor = paper
    }
}

/// Applies the paper field background used across the main app shell.
struct BrandScreenBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(BrandTheme.ColorToken.paper.ignoresSafeArea())
    }
}

extension View {
    func brandScreenBackground() -> some View {
        modifier(BrandScreenBackgroundModifier())
    }

    func brandAccentTint() -> some View {
        tint(AppConfiguration.Colors.primary)
    }
}