// Revision 2's screens (revision-2.md › First prototype; ui.md › Scene: Title, Scene: Game choice,
// Scene: Cut, Scene: Result): the title, the game choice that fades in from it, the cut for the
// crib with the hand's target, and the hand's result in a run.
import CardKit
import CribMaze
import SwiftUI

/// The title: the game's name over the felt. A tap anywhere goes on to the game choice.
struct TitleView: View {
    let start: () -> Void
    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("Noddy\nYookerspiel").font(Theme.font(46, .bold)).multilineTextAlignment(.center)
                .foregroundStyle(Theme.gold).shadow(color: Theme.gold.opacity(0.6), radius: 12)
            Text("a cribbage grid run").font(Theme.font(16, .medium)).opacity(0.7)
            Spacer()
            Text("Tap to start").font(Theme.font(17, .semibold)).foregroundStyle(Theme.cyan)
                .shadow(color: Theme.cyan.opacity(0.6), radius: 6)
            Spacer().frame(height: 60)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.felt)
        .foregroundStyle(Theme.feltText)
        .contentShape(Rectangle())
        .onTapGesture(perform: start)
    }
}

/// The game choice: timed (the default, highlighted), endless, and challenges, greyed for later.
struct ChooseView: View {
    let pick: (String) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("CHOOSE A GAME").font(Theme.font(11, .bold)).tracking(0.8).opacity(0.7)
            Text("Noddy Yookerspiel").font(Theme.font(28, .bold)).foregroundStyle(Theme.gold)
                .padding(.bottom, 10)
            choice("Timed", "8 hands, 3 minutes on the grid each. Beat every hand's target.", highlighted: true) { pick("timed") }
            choice("Endless", "No clock: the stock is the limit. Targets keep rising until you miss one.", highlighted: false) { pick("endless") }
            choice("Challenges", "Coming later.", highlighted: false, enabled: false) {}
            Spacer()
        }
        .padding(.horizontal, 24).padding(.top, 70).padding(.bottom, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.felt)
        .foregroundStyle(Theme.feltText)
    }

    private func choice(_ title: String, _ text: String, highlighted: Bool, enabled: Bool = true, _ action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(Theme.font(22, .bold))
                Spacer()
                if highlighted { Text("DEFAULT").font(Theme.font(10, .bold)).tracking(0.8).padding(.horizontal, 6).frame(height: 16)
                    .background(Capsule().fill(Theme.gold)).foregroundStyle(Theme.felt) }
            }
            Text(text).font(Theme.font(14, .regular)).opacity(0.8).fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(highlighted ? Theme.gold : Theme.rim, lineWidth: highlighted ? 2 : 1))
        .shadow(color: highlighted ? Theme.gold.opacity(0.35) : .clear, radius: 10)
        .opacity(enabled ? 1 : 0.4)
        .contentShape(Rectangle())
        .onTapGesture { if enabled { action() } }
    }
}

/// The cut for the crib, then the hand's target, before the deal. Low card has the crib.
struct CutView: View {
    let cut: CutState
    let deal: () -> Void
    @State private var shown = false
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(cut.hands > 0 ? "HAND \(cut.hand) OF \(cut.hands)" : "HAND \(cut.hand)").font(Theme.font(11, .bold)).tracking(0.8).opacity(0.7)
            Text("Cut for the crib").font(Theme.font(24, .bold)).foregroundStyle(Theme.cyan).shadow(color: Theme.cyan.opacity(0.6), radius: 6)
            HStack(alignment: .top, spacing: 28) {
                side("YOU", cut.player, low: cut.crib)
                side("BOT", cut.bot, low: !cut.crib)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            Text(cut.crib ? "You cut low: the crib is yours this hand." : "The bot cut low: the crib is the bot's this hand.")
                .font(Theme.font(16, .semibold))
            if cut.recuts > 0 { Text("Tied \(cut.recuts == 1 ? "once" : "\(cut.recuts) times"), so you cut again.").font(Theme.font(14, .regular)).opacity(0.75) }
            VStack(alignment: .leading, spacing: 2) {
                Text("TARGET").font(Theme.font(11, .bold)).tracking(0.8).opacity(0.7)
                Text("\(cut.target) steps").font(Theme.font(44, .bold)).foregroundStyle(Theme.gold).shadow(color: Theme.gold.opacity(0.6), radius: 10)
                Text("Your show and the grid, together. Miss it and the run ends." + (cut.crib ? " With the crib, it's higher." : ""))
                    .font(Theme.font(14, .regular)).opacity(0.8).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 6)
            Spacer()
            Text("Deal").font(Theme.font(15, .semibold)).frame(maxWidth: .infinity).padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 10).fill(Theme.feltText)).foregroundStyle(Theme.felt)
                .contentShape(Rectangle()).onTapGesture(perform: deal)
        }
        .padding(.horizontal, 24).padding(.top, 56).padding(.bottom, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.overlay)
        .foregroundStyle(Theme.feltText)
        .onAppear { withAnimation(fx.motions.screens.cut.animation()) { shown = true } }
    }

    private func side(_ who: String, _ card: Card, low: Bool) -> some View {
        VStack(spacing: 8) {
            Text(who).font(Theme.font(11, .bold)).tracking(0.8).opacity(0.7)
            CardFace(card: card, width: 76)
                .overlay(RoundedRectangle(cornerRadius: Theme.cardRadius + 1.5).stroke(low ? Theme.gold : .clear, lineWidth: 3).padding(-1.5))
                .shadow(color: low ? Theme.gold.opacity(0.7) : .black.opacity(0.4), radius: low ? 10 : 4)
                .scaleEffect(shown ? 1 : 0.6).opacity(shown ? 1 : 0)
            Text(low ? "CRIB" : " ").font(Theme.font(10, .bold)).tracking(0.8).padding(.horizontal, 6).frame(height: 16)
                .background(Capsule().fill(low ? Theme.gold : .clear)).foregroundStyle(Theme.ink)
        }
    }
}

/// A run's hand result (ui.md › Scene: Result), replacing the turn summary: the target made or
/// missed, surplus, the clearing bonus and the prize; at the run's end, the score.
struct RunResultView: View {
    let session: GameSession
    var body: some View {
        let t = session.state?.totals
        let g = session.game
        let r = g?.results.last
        let steps = r?.steps ?? session.state?.steps ?? 0
        let target = r?.target ?? session.target ?? 0
        let made = steps >= target
        let over = g?.over ?? false
        VStack(alignment: .leading, spacing: 10) {
            if let g, let r { Text(g.turns > 0 ? "HAND \(r.turn) OF \(g.turns)" : "HAND \(r.turn)").font(Theme.font(11, .bold)).tracking(0.8).opacity(0.7) }
            Text(made ? "Target made" : "Target missed").font(Theme.font(24, .bold))
                .foregroundStyle(made ? Theme.cyan : Theme.leftOverText).shadow(color: (made ? Theme.cyan : Theme.leftOverText).opacity(0.6), radius: 6)
            Text("\(steps) steps").font(Theme.font(48, .bold)).foregroundStyle(Theme.gold).shadow(color: Theme.gold.opacity(0.6), radius: 10)
            Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 3) {
                row("Target", "\(target)")
                row(made ? "Surplus" : "Short by", made ? "+\(steps - target)" : "\(target - steps)")
                if let t {
                    row("The show", "\(t.openingSteps)")
                    row("Sets scored", "\(t.scores)")
                    row("Best set", t.best.map(String.init) ?? "none")
                    if t.clearBonus > 0 { row("Clearing bonus", "+\(t.clearBonus)") }
                }
            }.font(Theme.font(15, .regular))
            if made, let prize { Text(prize).font(Theme.font(17, .semibold)).foregroundStyle(Theme.gold).padding(.top, 4) }
            if over, let g {
                VStack(alignment: .leading, spacing: 4) {
                    Text("RUN OVER").font(Theme.font(11, .bold)).tracking(0.8).opacity(0.7)
                    Text(session.runCleared == true ? "Every target made" : "The run ends here").font(Theme.font(20, .bold))
                    Text("Score: \(g.steps) steps" + (g.mode == "endless" ? " · \(g.results.count) hand\(g.results.count == 1 ? "" : "s") reached" : ""))
                        .font(Theme.font(17, .semibold)).foregroundStyle(Theme.gold)
                }
                .padding(.top, 10)
            } else if let g {
                Text("Run so far: \(g.steps) steps").font(Theme.font(15, .regular)).opacity(0.8).padding(.top, 4)
                DeckPanel(deck: g.deck, shared: g.shared, changes: lastChanges, compact: false).padding(.top, 6)
            }
            Spacer()
            if over {
                pbtn("Back to the game choice") { session.toChoose() }
            } else {
                pbtn("Next hand") { session.nextTurn() }
            }
        }
        .padding(.horizontal, 24).padding(.top, 56).padding(.bottom, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.overlay)
        .foregroundStyle(Theme.feltText)
    }
    private var lastChanges: (made: Set<Int>, burned: Set<Int>) {
        guard let r = session.game?.results.last else { return ([], []) }
        return (Set(r.made.map(\.id)), Set(r.burned.map(\.id)))
    }
    private var prize: String? {
        guard let r = session.game?.results.last, let tier = r.tier, let special = r.prize else { return nil }
        return "\(tier.capitalized) prize: a \(special), for your power jokers"
    }
    private func row(_ a: String, _ b: String) -> some View {
        GridRow { Text(a); Text(b).fontWeight(.semibold).monospacedDigit().gridColumnAlignment(.trailing) }
    }
    private func pbtn(_ title: String, _ action: @escaping () -> Void) -> some View {
        Text(title).font(Theme.font(15, .semibold)).frame(maxWidth: .infinity).padding(.vertical, 9)
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.feltText)).foregroundStyle(Theme.felt)
            .contentShape(Rectangle()).onTapGesture(perform: action)
    }
}
