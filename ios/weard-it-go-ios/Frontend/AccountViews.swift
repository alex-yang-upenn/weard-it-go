import SwiftUI

struct AccountEntryView: View {
    let store: FrontendStore
    @State private var creatingAccount = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var showReset = false

    private var valid: Bool {
        let address = email.trimmingCharacters(in: .whitespacesAndNewlines)
        return address.contains("@") && address.contains(".") && password.count >= 8
            && (!creatingAccount || !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Image(systemName: "eyeglasses").font(.system(size: 44, weight: .semibold)).foregroundStyle(FrontendStyle.accent).accessibilityHidden(true)
                    MonoCaption("Wear’d it go")
                    Text(creatingAccount ? "Create your account" : "Never lose\nyour things.").font(AppFont.display(48))
                    Text("Your glasses remember where you left things, so you don’t have to.").font(AppFont.text(19, relativeTo: .title3)).foregroundStyle(FrontendStyle.secondaryText)
                    FrontendCard {
                        VStack(alignment: .leading, spacing: 16) {
                            if creatingAccount {
                                TextField("Name", text: $name).textContentType(.name)
                            }
                            TextField("Email", text: $email).keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never).autocorrectionDisabled().textContentType(.emailAddress)
                            SecureField("Password (8 or more characters)", text: $password)
                            Text("Demo only: use made-up details. No credentials are sent, stored, or verified.").font(.footnote).foregroundStyle(.secondary)
                        }.textFieldStyle(.roundedBorder)
                    }
                    Button(creatingAccount ? "Create demo account" : "Sign in to demo") { enterDemo() }
                        .buttonStyle(PrimaryActionStyle()).disabled(!valid)
                    Button(creatingAccount ? "Already have an account? Sign in" : "Create an account") { creatingAccount.toggle() }
                        .frame(minHeight: 44)
                    Button("Forgot password?") { showReset = true }.frame(minHeight: 44)
                    Button("Explore the demo") {
                        store.name = "Alex"
                        store.email = "alex@example.com"
                        store.signedIn = true
                    }.frame(maxWidth: .infinity, minHeight: 44).buttonStyle(.bordered)
                }.padding(24)
            }.background(FrontendStyle.background)
                .alert("Password reset preview", isPresented: $showReset) {
                    Button("OK", role: .cancel) { }
                } message: {
                    Text("There is no account server yet, so no email will be sent. Use any made-up password of at least 8 characters to explore the demo.")
                }
        }
    }

    private func enterDemo() {
        store.name = creatingAccount ? name.trimmingCharacters(in: .whitespacesAndNewlines) : "Alex"
        store.email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        password = ""
        store.signedIn = true
    }
}

struct AccountSettingsView: View {
    @Bindable var store: FrontendStore
    let developerSession: DeveloperSession
    let openGlasses: () -> Void
    @AppStorage("frontend.largerText") private var largerText = false
    @AppStorage("frontend.appearance") private var appearance = AppAppearance.dark
    @AppStorage(StreamSettings.Key.backendURL) private var backendURL = StreamSettings().backendURL
    @State private var showDeveloperTools = false
    @State private var confirmSignOut = false

    var body: some View {
        Form {
            Section { ConnectionIndicator(openGlasses: openGlasses) }.listRowBackground(Color.clear)
            Section("Your account") {
                TextField("Name", text: $store.name).textContentType(.name)
                LabeledContent("Email", value: store.email)
                Text("Demo account · changes last for this session.").font(.footnote).foregroundStyle(.secondary)
            }
            Section {
                TextField("http://192.168.1.20:8000", text: $backendURL)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } header: {
                Text("Backend")
            } footer: {
                Text("To fill this in, open localhost:8000/connect on the Mac running the backend and scan the code with your iPhone Camera.\n\nYour user ID: \(UserIdentity.userID)")
            }
            Section("Appearance") {
                Picker("Theme", selection: $appearance) {
                    ForEach(AppAppearance.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
            }
            Section("Accessibility") {
                Toggle("Larger text", isOn: $largerText)
                Text("Your iPhone’s text size and VoiceOver settings are supported. This app does not use decorative animations.").font(.footnote).foregroundStyle(.secondary)
            }
            Section("Privacy") {
                NavigationLink("Recording & saved sightings") {
                    List {
                        Section("Recording") { Text("While recording, video and location from your glasses are sent to your backend and indexed so you can search them.") }
                        Section("Reference photos") { Text("Photos you add to items stay on your phone and are not uploaded.") }
                        Section("Saved items") { Text("Items and account changes reset on sign-out or app restart. Remove individual items from their detail screen.") }
                    }.navigationTitle("Privacy")
                }
            }
            #if DEBUG
            Section("Development") {
                Button { showDeveloperTools = true } label: { Label("Developer tools", systemImage: "ladybug") }
                Text("Real pairing, streaming, location, and backend settings.").font(.footnote).foregroundStyle(.secondary)
            }
            #endif
            Section {
                Button("Sign out", role: .destructive) { confirmSignOut = true }
                    .confirmationDialog("Sign out and reset demo items?", isPresented: $confirmSignOut, titleVisibility: .visible) {
                        Button("Sign out", role: .destructive) { developerSession.controller?.stop(); store.signOut() }
                        Button("Cancel", role: .cancel) { }
                    }
            }
        }
        .scrollContentBackground(.hidden)
        .background(FrontendStyle.background)
        .navigationTitle("Settings")
        .sheet(isPresented: $showDeveloperTools) { DeveloperToolsHost(session: developerSession) }
    }
}
