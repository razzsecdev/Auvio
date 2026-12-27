import AuvioCore
import InnerTube
import Perception
import SwiftUI

/// Root for the avatar in every tab. The switcher remains a separate sheet so
/// the account page can still present it directly.
struct ProfileHub: View {
    @RequiredEnvironment(\.auvioAppModel) private var model
    @RequiredEnvironment(\.auvioAppRouter) private var router
    @RequiredEnvironment(\.auvioPlayer) private var player
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        WithPerceptionTracking {
            let identity = AccountIdentity(model.accounts)
            let artwork = player.currentSong?.thumbnailUrl
            let signedIn = identity.signedIn
            VStack(spacing: 0) {
                HStack(spacing: 9) {
                    Image("AuvioMark").resizable().scaledToFit().frame(width: 32, height: 32)
                        .accessibilityHidden(true)
                    Text("Auvio").font(.system(.title, design: .rounded, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.65)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button { router.dismissSheet() } label: {
                        Image(systemName: "xmark").font(.headline)
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            .frame(width: 44, height: 44)
                            .modifier(AuvioGlass(shape: Circle(), interactive: true))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L10n.close)
                }
                .padding(.vertical, 18)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        identityCard(identity, artwork: artwork)
                        VStack(spacing: 0) {
                            row(L10n.listenTogether, "person.2.fill", .indigo,
                                id: "profile.together") { open(.listenTogether) }
                            Divider().padding(.leading, 64)
                            row(L10n.replay, "chart.bar.fill", .orange, id: "profile.replay") { open(.replay) }
                            Divider().padding(.leading, 64)
                            row(L10n.listeningHistory, AppSymbol.history, .teal,
                                id: "profile.history") { open(.history) }
                            Divider().padding(.leading, 64)
                            row(L10n.downloads, "arrow.down.circle.fill", .blue,
                                id: "profile.downloads") { open(.downloads) }
                        }
                        .modifier(AuvioGlass(shape: RoundedRectangle(cornerRadius: 26, style: .continuous)))

                        VStack(spacing: 0) {
                            if !signedIn {
                                row(L10n.accountIntegrations, "link", .purple,
                                    id: "profile.account") { open(.account) }
                                Divider().padding(.leading, 64)
                            }
                            row(L10n.settings, AppSymbol.settings, .gray, id: "profile.settings") { open(.settings) }
                        }
                        .modifier(AuvioGlass(shape: RoundedRectangle(cornerRadius: 26, style: .continuous)))
                        Text(verbatim: "Auvio " + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""))
                            .font(.footnote.weight(.medium)).foregroundStyle(.secondary)
                            .padding(.vertical, 6)
                    }
                    .padding(.bottom, 20)
                }
            }
            .frame(maxWidth: 560)
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity)
            .background {
                ArtworkPaletteReader(artwork: artwork, artPixels: ArtworkSize.row) { palette in
                    LinearGradient(colors: [palette.washColor.opacity(0.20), .clear, palette.accentColor.opacity(0.16)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                        .background(AuvioCanvas(tab: .home)).ignoresSafeArea()
                }
            }
            .presentationDragIndicator(.visible)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("profile.hub")
        }
    }

    private func identityCard(_ identity: AccountIdentity, artwork: String?) -> some View {
        let signedIn = identity.signedIn
        let name = identity.account?.name ?? identity.channelName ?? L10n.switchAccount
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 14))
        return VStack(spacing: 0) {
            Button {
                if signedIn { open(.account) } else { router.present(.googleSignIn) }
            } label: {
                layout {
                    AccountAvatar(url: signedIn ? identity.account?.thumbnailUrl : nil, size: 64)
                        .padding(5)
                        .modifier(AuvioGlass(shape: Circle()))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(signedIn ? name : L10n.signInYoutubeMusic)
                            .font(.system(.title2, design: .rounded, weight: .bold)).lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                        Text(signedIn ? L10n.accountIntegrations : L10n.personalizedRecommendations)
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if !typeSize.isAccessibilitySize { chevron }
                }
                .padding(18)
                .contentShape(Rectangle())
            }
            .multilineTextAlignment(.leading)
            .buttonStyle(.plain)
            .accessibilityIdentifier(signedIn ? "profile.account" : "profile.signIn")
            if signedIn || !identity.accounts.isEmpty {
                Divider().padding(.horizontal, 18)
                row(L10n.switchAccount, "arrow.left.arrow.right", .blue, id: "profile.switch") {
                    Task { await model.accounts.loadChannels() }
                    router.present(.profileSwitcher)
                }
            }
        }
        .background {
            ArtworkPaletteReader(artwork: artwork ?? identity.account?.thumbnailUrl) { palette in
                LinearGradient(colors: [palette.accentColor.opacity(0.25), .clear],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .background(AppTheme.surface.opacity(0.82))
                    .auvioRibbon(palette.accentColor.opacity(0.14))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.35)))
    }

    private var chevron: some View {
        Image(systemName: "chevron.forward").font(.footnote.bold())
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .foregroundStyle(.secondary).accessibilityHidden(true)
    }

    private func row(_ title: String, _ icon: String, _ tint: Color, id: String,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.body.weight(.medium))
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    .foregroundStyle(tint).frame(width: 40, height: 40)
                    .background(tint.opacity(0.17), in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.30)))
                    .accessibilityHidden(true)
                Text(title).font(.system(.body, design: .rounded, weight: .semibold))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                chevron
            }
            .frame(minHeight: 54)
            .padding(.horizontal, 14)
            .padding(.vertical, typeSize.isAccessibilitySize ? 9 : 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private func open(_ route: AppRoute) {
        Haptics.shared.play(.select)
        router.dismissSheet()
        if router.path(for: router.selectedTab).last != route { router.open(route) }
    }
}
