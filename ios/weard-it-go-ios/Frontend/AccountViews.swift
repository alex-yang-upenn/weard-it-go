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
                    Image(systemName: "eyeglasses").font(.largeTitle).foregroundStyle(FrontendStyle.green).accessibilityHidden(true)
                    Text("WEAR’D IT GO").font(.caption.weight(.semibold)).tracking(1)
                    Text(creatingAccount ? "Create your account" : "Find your things.\nFeel at home.").font(.largeTitle.bold())
                    Text("A little help remembering where you left things.").foregroundStyle(.secondary)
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
                }.padding(26)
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
    @AppStorage("frontend.appearance") private var appearance = AppAppearance.system
    @State private var showDeveloperTools = false
    @State private var confirmSignOut = false

    var body: some View {
        Form {
            Section { ConnectionIndicator(store: store, openGlasses: openGlasses) }.listRowBackground(Color.clear)
            Section("Your account") {
                TextField("Name", text: $store.name).textContentType(.name)
                LabeledContent("Email", value: store.email)
                Text("Demo account · changes last for this session.").font(.footnote).foregroundStyle(.secondary)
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
                        Section("Demo data") { Text("All sightings are samples. Photos you choose are used only for an in-memory preview. Nothing is uploaded.") }
                        Section("Recording") { Text("The Glasses tab simulates recording. Developer tools can start real streaming and use the configured backend.") }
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
        .navigationTitle("Settings")
        .sheet(isPresented: $showDeveloperTools) { DeveloperToolsHost(session: developerSession) }
    }
}
