import SwiftUI

struct TaskListView: View {
    enum Filter: String, CaseIterable, Identifiable {
        case all = "All"
        case active = "Active"
        case completed = "Done"
        var id: String { rawValue }
    }

    @EnvironmentObject private var auth: AuthViewModel
    @EnvironmentObject private var taskVM: TaskViewModel

    @State private var searchText = ""
    @State private var filter: Filter = .all
    @State private var editorMode: TaskEditorView.Mode?
    @State private var showSignOutConfirm = false

    private var completedCount: Int { taskVM.tasks.filter(\.isCompleted).count }
    private var remainingCount: Int { taskVM.tasks.count - completedCount }
    private var progress: CGFloat {
        taskVM.tasks.isEmpty ? 0 : CGFloat(completedCount) / CGFloat(taskVM.tasks.count)
    }

    private var firstName: String {
        if let name = auth.user?.displayName, !name.isEmpty {
            return name.components(separatedBy: " ").first ?? name
        }
        return auth.user?.email?.components(separatedBy: "@").first ?? "there"
    }

    private var filteredTasks: [TodoTask] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return taskVM.tasks.filter { task in
            let matchesFilter: Bool
            switch filter {
            case .all: matchesFilter = true
            case .active: matchesFilter = !task.isCompleted
            case .completed: matchesFilter = task.isCompleted
            }
            guard matchesFilter else { return false }
            guard !query.isEmpty else { return true }
            return task.title.localizedCaseInsensitiveContains(query)
                || task.details.localizedCaseInsensitiveContains(query)
        }
    }

    private func count(for item: Filter) -> Int {
        switch item {
        case .all: return taskVM.tasks.count
        case .active: return remainingCount
        case .completed: return completedCount
        }
    }

    var body: some View {
        NavigationStack {
            List {
                topBar
                    .padding(.horizontal, 20)
                    .padding(.top, 18)
                    .padding(.bottom, 26)
                    .cleanRow()

                introduction
                    .padding(.horizontal, 20)
                    .padding(.bottom, 22)
                    .cleanRow()

                progressCard
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                    .cleanRow()

                searchField
                    .padding(.horizontal, 20)
                    .padding(.bottom, 14)
                    .cleanRow()

                filterChips
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                    .cleanRow()

                sectionHeading
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
                    .cleanRow()

                if taskVM.isLoading {
                    ProgressView("Loading tasks…")
                        .tint(Theme.accent)
                        .frame(maxWidth: .infinity, minHeight: 180)
                        .cleanRow()
                } else if filteredTasks.isEmpty {
                    emptyState
                        .padding(.horizontal, 20)
                        .cleanRow()
                } else {
                    ForEach(filteredTasks) { task in
                        TaskRowView(task: task,
                                    onToggle: { taskVM.toggleCompleted(task) },
                                    onEdit: { editorMode = .edit(task) })
                            .padding(.horizontal, 20)
                            .padding(.bottom, 10)
                            .cleanRow()
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) { taskVM.delete(task) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .leading) {
                                Button { editorMode = .edit(task) } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(Theme.action)
                            }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) { addBar }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $editorMode) { mode in
                TaskEditorView(mode: mode)
                    .presentationDragIndicator(.visible)
            }
            .confirmationDialog("Sign out of your account?", isPresented: $showSignOutConfirm,
                                titleVisibility: .visible) {
                Button("Sign out", role: .destructive) { auth.signOut() }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Error", isPresented: errorBinding) {
                Button("OK", role: .cancel) { taskVM.errorMessage = nil }
            } message: {
                Text(taskVM.errorMessage ?? "")
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(Theme.action,
                            in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            Text("SIAM TODO")
                .font(.caption.weight(.heavy))
                .tracking(1.6)
                .foregroundStyle(Theme.ink)

            Spacer()

            Menu {
                if let email = auth.user?.email { Text(email) }
                Button("Sign out", role: .destructive) { showSignOutConfirm = true }
            } label: {
                Text(String(firstName.prefix(1)).uppercased())
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 38, height: 38)
                    .background(Theme.accentSoft, in: Circle())
            }
            .accessibilityLabel("Account menu")
        }
    }

    private var introduction: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("HELLO, \(firstName.uppercased())")
                .font(.caption.weight(.bold))
                .tracking(1.2)
                .foregroundStyle(Theme.accent)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text("Your day, in focus.")
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .tracking(-1)
                .foregroundStyle(Theme.ink)

            Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
        }
    }

    private var progressCard: some View {
        HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 7) {
                Text("YOUR PROGRESS")
                    .font(.caption2.weight(.bold))
                    .tracking(1.5)
                    .foregroundStyle(Theme.mint)

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(remainingCount)")
                        .font(.system(size: 58, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                    Text(remainingCount == 1 ? "task left" : "tasks left")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.84))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.75)

                Text(taskVM.tasks.isEmpty
                     ? "A fresh start is one tap away."
                     : "\(completedCount) of \(taskVM.tasks.count) completed")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.72))
            }

            Spacer(minLength: 0)

            ZStack {
                Circle()
                    .stroke(.white.opacity(0.18), lineWidth: 9)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Theme.mint, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.3), value: progress)
                Text("\(Int(progress * 100))%")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
            }
            .frame(width: 82, height: 82)
            .accessibilityLabel("\(Int(progress * 100)) percent complete")
        }
        .foregroundStyle(.white)
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.hero,
                    in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var searchField: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.muted)
            TextField("Search your tasks", text: $searchText)
                .foregroundStyle(Theme.ink)
                .autocorrectionDisabled()
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 52)
        .background(Theme.surface,
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Theme.line, lineWidth: 1)
        }
    }

    private var filterChips: some View {
        HStack(spacing: 8) {
            ForEach(Filter.allCases) { item in
                let selected = filter == item
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { filter = item }
                } label: {
                    HStack(spacing: 5) {
                        Text(item.rawValue)
                        Text("\(count(for: item))")
                            .font(.caption2.weight(.bold))
                            .opacity(selected ? 0.8 : 0.65)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(selected ? Color.white : Theme.muted)
                    .frame(maxWidth: .infinity)
                    .frame(height: 42)
                    .background(selected ? Theme.action : Theme.surface,
                                in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .overlay {
                        if !selected {
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .strokeBorder(Theme.line, lineWidth: 1)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var sectionHeading: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Your tasks")
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.ink)
            Spacer()
            Text("\(filteredTasks.count) shown")
                .font(.caption.weight(.medium))
                .foregroundStyle(Theme.muted)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: taskVM.tasks.isEmpty ? "checklist" : "line.3.horizontal.decrease.circle")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(Theme.accent)
                .frame(width: 76, height: 76)
                .background(Theme.accentSoft, in: Circle())

            Text(taskVM.tasks.isEmpty ? "Nothing on your list yet" : "No tasks found")
                .font(.headline)
                .foregroundStyle(Theme.ink)

            Text(taskVM.tasks.isEmpty
                 ? "Add a task and make today count."
                 : "Try another search or change the filter.")
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 230)
    }

    private var addBar: some View {
        Button {
            editorMode = .add
        } label: {
            Label("New task", systemImage: "plus")
        }
        .buttonStyle(PrimaryButtonStyle())
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .background(Theme.background)
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { taskVM.errorMessage != nil },
            set: { if !$0 { taskVM.errorMessage = nil } }
        )
    }
}

private extension View {
    func cleanRow() -> some View {
        listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}
