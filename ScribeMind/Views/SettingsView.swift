import SwiftUI

struct SettingsView: View {
    @AppStorage("openai_api_key") private var apiKey = ""
    @AppStorage("openai_model") private var selectedModel = "gpt-4o-mini"

    private let availableModels = ["gpt-4o-mini", "gpt-4o"]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("sk-xxxxxxxxxxxxxxxx", text: $apiKey)
                        .textContentType(.password)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } header: {
                    Text("API Key da OpenAI")
                } footer: {
                    Text("Sua chave é armazenada localmente no dispositivo e nunca é compartilhada.")
                }

                Section("Modelo da IA") {
                    Picker("Modelo", selection: $selectedModel) {
                        ForEach(availableModels, id: \.self) { model in
                            Text(model).tag(model)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(apiKey.isEmpty ? .red : .green)
                        Text(apiKey.isEmpty ? "Nenhuma chave configurada" : "Chave configurada")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Configurações")
        }
    }
}

#Preview {
    SettingsView()
}
