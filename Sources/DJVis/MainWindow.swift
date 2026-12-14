import SwiftUI

/// The control window, left to right: the crew's faces, the soundboard and the settings. Each can be
/// shown or hidden (⌘E, ⌘S, ⌘,), and the dividers between them can be dragged to change their widths.
struct MainWindow: View {
    @ObservedObject var model: AppModel

    var body: some View {
        Group {
            if !model.showsFaces && !model.showsSoundboard && !model.showsSettings {
                ContentUnavailableView("Nothing shown", systemImage: "rectangle.split.3x1",
                                       description: Text("⌘E shows the faces, ⌘S the soundboard, ⌘, the settings."))
            } else {
                HSplitView {
                    if model.showsFaces {
                        FaceList(model: model)
                            .frame(minWidth: 96, idealWidth: 120, maxWidth: 420, maxHeight: .infinity)
                    }
                    if model.showsSoundboard {
                        SoundboardView(board: model.soundboard, model: model)
                            .frame(minWidth: 420, idealWidth: 640, maxWidth: .infinity, maxHeight: .infinity)
                            .layoutPriority(1)
                    }
                    if model.showsSettings {
                        ControlPanel(model: model)
                            .frame(minWidth: 300, idealWidth: 420, maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }
        .frame(minWidth: 320, minHeight: 480)
    }
}

/// Vertical list of the crew's faces (as cut out), with a + that opens the faces folder.
/// Clicking a face (or its eye) hides it (moves it to faces/hidden, so it isn't shown in the visualizer) or brings it back.
private struct FaceList: View {
    @ObservedObject var model: AppModel

    var body: some View {
        let shown = model.faces.filter { !$0.hidden }, hidden = model.faces.filter(\.hidden)
        VStack(spacing: 8) {
            Button { model.openFacesFolder() } label: {
                Image(systemName: "plus").font(.title2.bold()).frame(width: 72, height: 40)
            }
            .buttonStyle(.bordered)
            .help("Open the faces folder: drop photos in there")
            ScrollView {
                // One column when narrow, more as the column is dragged wider.
                let columns = [GridItem(.adaptive(minimum: 90), spacing: 10)]
                LazyVStack(spacing: 10) {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(shown) { FaceCell(entry: $0, model: model) }
                    }
                    if !hidden.isEmpty {
                        Text("Hidden").font(.caption2.bold()).foregroundStyle(.secondary).padding(.top, 6)
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(hidden) { FaceCell(entry: $0, model: model) }
                        }
                    }
                    if model.faces.isEmpty {
                        Text("No faces yet").font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, 8)
            }
            if !hidden.isEmpty {
                Button { model.unhideAllFaces() } label: {
                    Label("Unhide all", systemImage: "eye").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .padding(.horizontal, 8)
                .help("Bring every hidden face back into the visualizer")
            }
        }
        .padding(.vertical, 10)
    }
}

private struct FaceCell: View {
    let entry: PirateRoster.Entry
    let model: AppModel

    var body: some View {
        VStack(spacing: 3) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if let image = entry.image {
                        Image(decorative: image, scale: 1).resizable().scaledToFit()
                    } else {
                        ProgressView().controlSize(.small)
                    }
                }
                .frame(width: 84, height: 84)
                .background(Color.gray.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                .opacity(entry.hidden ? 0.35 : 1)
                .contentShape(Rectangle())
                .onTapGesture { model.setHidden(entry, !entry.hidden) }
                .help(tr(entry.hidden ? "Click to show this face again" : "Click to hide this face from the visualizer"))
                Button { model.setHidden(entry, !entry.hidden) } label: {
                    Image(systemName: entry.hidden ? "eye.slash.fill" : "eye.fill")
                        .font(.caption)
                        .padding(5)
                        .background(.regularMaterial, in: Circle())
                }
                .buttonStyle(.plain)
                .help(tr(entry.hidden ? "Show this face again" : "Hide this face from the visualizer"))
                .offset(x: 4, y: -4)
            }
            Text(entry.name).font(.caption2).lineLimit(1).truncationMode(.middle).frame(width: 90)
                .foregroundStyle(entry.hidden ? .secondary : .primary)
        }
    }
}
