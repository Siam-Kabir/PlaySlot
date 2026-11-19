import SwiftUI

struct TaskEditorView: View {
    enum Mode: Identifiable {
        case add
        case edit(TodoTask)

        var id: String {
            switch self {
            case .add: return "add"
            case .edit(let task): return task.id
            }
        }
    }

    let mode: Mode

    @EnvironmentObject private var taskVM: TaskViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var details: String
    @State private var isCompleted: Bool
    @State private var showDeleteConfirm = false

    init(mode: Mode) {
        self.mode = mode
        switch mode {
        case .add:
            _title = State(initialValue: "")
            _details = State(initialValue: "")
            _isCompleted = State(initialValue: false)
        case .edit(let task):
            _title = State(initialValue: task.title)
            _details = State(initialValue: task.details)
            _isCompleted = State(initialValue: task.isCompleted)
        }
    }

    private var editingTask: TodoTask? {
        if case .edit(let task) = mode { return task }
        return nil
    }

    private var isEditing: Bool { editingTask != nil }
    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(isEditing ? "MAKE IT CLEAR" : "START WITH ONE THING")
                            .font(.caption.weight(.bold))
                            .tracking(1.2)
                            .foregroundStyle(Theme.accent)

                        Text(isEditing ? "Refine your task." : "What's on your mind?")
                            .font(.system(.largeTitle, design: .rounded).weight(.bold))
                            .tracking(-1)
                            .foregroundStyle(Theme.ink)

                        Text(isEditing
                             ? "Keep the details useful and easy to scan."
                             : "Give it a name now. You can add the details later.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.muted)
                    }

                    VStack(alignment: .leading, spacing: 22) {
                        VStack(alignment: .leading, spacing: 9) {
                            fieldLabel("TASK NAME")
                            TextField("e.g. Finish the lab report", text: $title)
                                .foregroundStyle(Theme.ink)
                                .padding(.horizontal, 16)
                                .frame(minHeight: 56)
                                .background(Theme.surface,
                                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(Theme.line, lineWidth: 1)
                                }
                        }

                        VStack(alignment: .leading, spacing: 9) {
                            HStack {
                                fieldLabel("DETAILS")
                                Spacer()
                                Text("OPTIONAL")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Theme.muted)
                            }

                            ZStack(alignment: .topLeading) {
                                if details.isEmpty {
                                    Text("Add notes, context, or a reminder to yourself…")
                                        .font(.body)
                                        .foregroundStyle(Theme.muted)
                                        .padding(.top, 8)
                                        .padding(.leading, 5)
                                        .allowsHitTesting(false)
                                }
                                TextEditor(text: $details)
                                    .foregroundStyle(Theme.ink)
                                    .scrollContentBackground(.hidden)
                                    .frame(minHeight: 150)
                            }
                            .padding(12)
                            .background(Theme.surface,
                                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(Theme.line, lineWidth: 1)
                            }
                        }
                    }

                    if isEditing {
                        VStack(alignment: .leading, spacing: 14) {
                            fieldLabel("STATUS")
                            Toggle(isOn: $isCompleted) {
                                HStack(spacing: 12) {
                                    Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle.dotted")
                                        .font(.title3)
                                        .foregroundStyle(Theme.accent)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(isCompleted ? "Completed" : "In progress")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(Theme.ink)
                                        Text("Keep your progress up to date")
                                            .font(.caption)
                                            .foregroundStyle(Theme.muted)
                                    }
                                }
                            }
                            .tint(Theme.action)
                            .padding(16)
                            .background(Theme.surface,
                                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(Theme.line, lineWidth: 1)
                            }
                        }

                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            Label("Delete task", systemImage: "trash")
                                .font(.subheadline.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 6)
                    }
                }
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button(isEditing ? "Save changes" : "Add task") { save() }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(trimmedTitle.isEmpty)
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 10)
                    .background(Theme.background)
            }
            .navigationTitle(isEditing ? "Edit task" : "New task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .confirmationDialog("Delete this task?", isPresented: $showDeleteConfirm,
                                titleVisibility: .visible) {
                Button("Delete task", role: .destructive) {
                    if let task = editingTask {
                        taskVM.delete(task)
                        dismiss()
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func fieldLabel(_ label: String) -> some View {
        Text(label)
            .font(.caption.weight(.bold))
            .tracking(1.1)
            .foregroundStyle(Theme.muted)
    }

    private func save() {
        let cleanDetails = details.trimmingCharacters(in: .whitespacesAndNewlines)
        if var task = editingTask {
            task.title = trimmedTitle
            task.details = cleanDetails
            task.isCompleted = isCompleted
            taskVM.update(task)
        } else {
            taskVM.add(title: trimmedTitle, details: cleanDetails)
        }
        dismiss()
    }
}
