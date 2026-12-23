import SwiftUI
import PrismoEngine

/// The Broken Prism Tower: a floor strip on top, the floor's board below,
/// and the lens pick, floor-cleared and run-summary cards over it.
struct TowerScreen: View {
    let session: TowerSession

    var body: some View {
        ZStack {
            VStack(spacing: 6) {
                TowerStrip(session: session)
                    .padding(.horizontal, Metrics.sideMargin)
                if let floor = session.floor {
                    // A new identity per floor, so the board reports its frame to the new model.
                    GameScreen(model: floor)
                        .id(ObjectIdentifier(floor))
                } else {
                    Spacer()
                }
            }

            if session.showIntro, session.floor != nil, session.cleared == nil, !session.isOver {
                FloorIntroBanner(floor: session.floorInfo,
                                 limit: session.floor?.floorRules?.pieceLimit)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .allowsHitTesting(false)
            }

            overlays
        }
    }

    @ViewBuilder private var overlays: some View {
        if let cleared = session.cleared {
            FloorClearedView(session: session, cleared: cleared)
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
        } else if session.isOver {
            RunSummaryView(session: session)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
        } else if !session.run.lensOptions.isEmpty {
            LensPickView(session: session, options: session.run.lensOptions)
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
        }
    }
}

/// Floor progress dots (with Warden floors marked) and the lenses held.
struct TowerStrip: View {
    let session: TowerSession

    var body: some View {
        let run = session.run
        VStack(spacing: 6) {
            HStack(spacing: 5) {
                ForEach(TowerPlan.floors, id: \.number) { floor in
                    let done = floor.number <= run.floorsCleared
                    let current = floor.number == run.floor.number && !run.isOver
                    Group {
                        if floor.isWarden {
                            Image(systemName: "shield.lefthalf.filled")
                                .font(.system(size: 11, weight: .bold))
                        } else {
                            Circle().frame(width: 8, height: 8)
                        }
                    }
                    .foregroundStyle(done ? Palette.accent : current ? Palette.textPrimary : Palette.textSecondary.opacity(0.4))
                    .scaleEffect(current ? 1.25 : 1)
                    if floor.number % TowerPlan.floorsPerAct == 0, floor.number < TowerPlan.floors.count {
                        Rectangle().fill(.white.opacity(0.15)).frame(width: 1, height: 10)
                    }
                }
                Spacer(minLength: 6)
                Text(TowerText.actName(run.floor.act).uppercased())
                    .font(Typography.caption)
                    .foregroundStyle(Palette.textSecondary)
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.75), value: run.floorsCleared)

            if !run.lenses.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(run.lenses, id: \.self) { lens in
                            LensChip(lens: lens)
                        }
                    }
                }
            }
        }
        .padding(.top, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Floor \(run.floor.number) of \(TowerPlan.floors.count), \(run.lenses.count) lenses")
    }
}

/// A small pill with a held lens.
struct LensChip: View {
    let lens: Lens

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: TowerText.lensIcon(lens))
                .font(.system(size: 10, weight: .bold))
            Text(TowerText.lensName(lens))
                .font(Typography.caption)
        }
        .foregroundStyle(TowerText.lensColor(lens))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(TowerText.lensColor(lens).opacity(0.14)))
        .overlay(Capsule().stroke(TowerText.lensColor(lens).opacity(0.35), lineWidth: 1))
    }
}

/// "Floor 3 · Score 450 in 16 pieces", shown for a moment when a floor starts.
struct FloorIntroBanner: View {
    let floor: TowerFloor
    let limit: Int?

    var body: some View {
        VStack {
            VStack(spacing: 4) {
                Text(TowerText.floorTitle(floor))
                    .font(Typography.headline)
                    .foregroundStyle(floor.isWarden ? Palette.prismGradient : LinearGradient(colors: [.white], startPoint: .top, endPoint: .bottom))
                Text(TowerText.goal(floor, limit: limit))
                    .font(Typography.label)
                    .foregroundStyle(Palette.textSecondary)
                if let warden = floor.warden {
                    Text(TowerText.wardenRule(warden))
                        .font(Typography.label)
                        .foregroundStyle(Palette.accent)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.ultraThinMaterial))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(.white.opacity(0.15), lineWidth: 1))
            .padding(.horizontal, 32)
            .padding(.top, 150)
            Spacer()
        }
    }
}
