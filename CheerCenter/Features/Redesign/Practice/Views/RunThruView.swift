import SwiftUI

struct RunThruView: View {
    @StateObject var viewModel: RunThruViewModel
    let onEnd: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            RedesignColors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                header

                // Instruction
                Text("Tap a group or athlete to log a mistake")
                    .font(.subheadline)
                    .foregroundColor(RedesignColors.textSecondary)
                    .padding(.horizontal)
                    .padding(.top, 12)
                    .padding(.bottom, 8)

                // Sections
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(Array(viewModel.sections.enumerated()), id: \.element.id) { index, section in
                            RunThruSectionView(
                                section: section,
                                onTapTarget: { target in
                                    viewModel.tapTarget(target, inSection: index)
                                }
                            )
                            .padding(.horizontal)
                        }
                    }
                    .padding(.bottom, 24)
                }
            }
        }
        .sheet(isPresented: $viewModel.showMistakeSheet) {
            if let target = viewModel.selectedMistakeTarget {
                MistakeSheetView(
                    targetName: target.name,
                    onSelect: { type in
                        viewModel.logMistake(type: type)
                    },
                    onCancel: {
                        viewModel.cancelMistakeSheet()
                    }
                )
                .presentationDetents([.height(220)])
                .presentationBackground(RedesignColors.cardBackground)
            }
        }
        .task {
            await viewModel.startRunThru()
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("Run-Thru")
                .font(.title3.weight(.bold))
                .foregroundColor(RedesignColors.textPrimary)

            Spacer()

            if viewModel.isLive {
                liveIndicator
            }

            Button {
                viewModel.endRunThru()
                onEnd()
            } label: {
                Text("End")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(RedesignColors.textPrimary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(RedesignColors.mistake)
                    .cornerRadius(8)
            }
        }
        .padding(.horizontal)
        .padding(.top, 16)
        .padding(.bottom, 4)
    }

    private var liveIndicator: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(Color.red)
                .frame(width: 8, height: 8)
            Text("LIVE")
                .font(.caption.weight(.bold))
                .foregroundColor(Color.red)
        }
        .padding(.trailing, 8)
    }
}
