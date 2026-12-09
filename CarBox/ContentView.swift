import SwiftUI

struct ContentView: View {
    @StateObject private var model = BrowserModel()
    @ObservedObject private var carSession = CarSession.shared
    @State private var tab = 0
    @State private var query = ""
    @State private var address = ""
    @State private var videoAddress = ""
    @State private var videoURL: URL?
    @State private var videoError = false

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Label("CarBox", systemImage: "car.side.fill")
                            .font(.largeTitle.bold()).foregroundStyle(.cyan)
                        Text("YouTube ve internet tek yerde").foregroundStyle(.secondary)
                        Button {
                            model.open("https://m.youtube.com")
                            tab = 1
                        } label: {
                            Label("YouTube'u Aç", systemImage: "play.rectangle.fill")
                                .frame(maxWidth: .infinity, minHeight: 58)
                        }.buttonStyle(.borderedProminent)
                        TextField("YouTube'da ara", text: $query)
                            .textFieldStyle(.roundedBorder)
                            .submitLabel(.search)
                            .onSubmit(searchYouTube)
                        Button("YouTube'da Ara", action: searchYouTube)
                            .disabled(query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        Button {
                            model.open("https://www.google.com")
                            tab = 1
                        } label: {
                            Label("Google'ı Aç", systemImage: "globe")
                                .frame(maxWidth: .infinity, minHeight: 58)
                        }.buttonStyle(.bordered)
                        CarPlayPhonePanel()
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Yerel video / AirPlay").font(.headline)
                            TextField("HTTPS MP4 veya HLS (.m3u8) adresi", text: $videoAddress)
                                .textFieldStyle(.roundedBorder)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                            Button("Örnek HLS bağlantısını doldur") {
                                videoAddress = "https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8"
                            }
                            .font(.footnote)
                            HStack {
                                Button("Videoyu Aç") {
                                    guard let url = validatedVideoURL() else { return }
                                    videoURL = url
                                }.buttonStyle(.bordered)
                                Button {
                                    guard let url = validatedVideoURL() else { return }
                                    carSession.playVideo(url)
                                } label: {
                                    Label("Araç ekranında oynat", systemImage: "car.fill")
                                }
                                .buttonStyle(.bordered)
                                .disabled(!carSession.isCarConnected)
                            }
                            Text("AirPlay yalnızca uyumlu alıcılarla kullanılabilir; bu özellik CarPlay video aktarımı değildir.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        Text("Araç ekranındaki içerik yalnızca araç dururken ve “Park hâlindeyim” onayıyla açılır. Sürücü yolda video izlememelidir.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }.padding()
                }.navigationTitle("Ana Sayfa")
            }.tabItem { Label("Ana Sayfa", systemImage: "house.fill") }.tag(0)

            NavigationStack {
                VStack(spacing: 10) {
                    HStack {
                        TextField("Web adresi veya arama", text: $address)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .textFieldStyle(.roundedBorder)
                            .submitLabel(.go)
                            .onSubmit(go)
                        Button("Git", action: go)
                    }.padding(.horizontal)
                    HStack {
                        Button { model.goBack() } label: { Image(systemName: "chevron.left") }
                            .disabled(!model.canGoBack)
                        Spacer()
                        Button { model.goForward() } label: { Image(systemName: "chevron.right") }
                            .disabled(!model.canGoForward)
                        Spacer()
                        Button { model.reload() } label: { Image(systemName: "arrow.clockwise") }
                        Spacer()
                        Button { model.addFavorite() } label: { Image(systemName: "star") }
                            .disabled(model.currentURL == nil)
                        Spacer()
                        Button {
                            if let url = model.currentURL { carSession.sendPage(url) }
                        } label: {
                            Label("Araca gönder", systemImage: "car.fill")
                        }
                        .disabled(model.currentURL == nil || !carSession.isCarConnected)
                    }.padding(.horizontal, 24)
                    if model.isLoading {
                        ProgressView().padding(.horizontal)
                    }
                    if let error = model.errorMessage {
                        Text("Sayfa yüklenemedi: \(error)")
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .padding(.horizontal)
                    }
                    BrowserWebView(model: model)
                }.navigationTitle("Tarayıcı")
            }.tabItem { Label("Tarayıcı", systemImage: "globe") }.tag(1)

            NavigationStack {
                List {
                    ForEach(model.favorites, id: \.self) { url in
                        Button(url) { model.open(url); tab = 1 }
                    }.onDelete(perform: model.removeFavorites)
                }.navigationTitle("Favoriler")
            }.tabItem { Label("Favoriler", systemImage: "star.fill") }.tag(2)

            NavigationStack {
                List {
                    ForEach(model.history, id: \.self) { url in
                        Button(url) { model.open(url); tab = 1 }
                    }
                    Button("Geçmişi Temizle", role: .destructive) { model.clearHistory() }
                }.navigationTitle("Geçmiş")
            }.tabItem { Label("Geçmiş", systemImage: "clock") }.tag(3)
        }
        .sheet(isPresented: Binding(
            get: { videoURL != nil },
            set: { if !$0 { videoURL = nil } }
        )) {
            if let url = videoURL {
                NavigationStack {
                    ExternalVideoPlayer(url: url)
                        .ignoresSafeArea(edges: .bottom)
                        .navigationTitle("Video")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            Button("Kapat") { videoURL = nil }
                        }
                }
            }
        }
        .alert("Geçersiz video bağlantısı", isPresented: $videoError) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("HTTPS üzerinden doğrudan MP4 veya HLS (.m3u8) bağlantısı gir.")
        }
    }

    private func validatedVideoURL() -> URL? {
        let value = videoAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: value),
              url.scheme == "https",
              url.host != nil,
              ["mp4", "m3u8"].contains(url.pathExtension.lowercased()) else {
            videoError = true
            return nil
        }
        return url
    }

    private func searchYouTube() {
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        var parts = URLComponents(string: "https://www.youtube.com/results")!
        parts.queryItems = [URLQueryItem(name: "search_query", value: query)]
        if let url = parts.url { model.open(url.absoluteString); tab = 1 }
    }
    private func go() {
        let value = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        if value.contains(" ") || (!value.contains(".") && !value.contains("://")) {
            var parts = URLComponents(string: "https://www.google.com/search")!
            parts.queryItems = [URLQueryItem(name: "q", value: value)]
            if let url = parts.url { model.open(url.absoluteString) }
        } else {
            let candidate = value.contains("://") ? value : "https://" + value
            if let url = URL(string: candidate), url.scheme == "https", url.host != nil {
                model.open(candidate)
            } else {
                var parts = URLComponents(string: "https://www.google.com/search")!
                parts.queryItems = [URLQueryItem(name: "q", value: value)]
                if let url = parts.url { model.open(url.absoluteString) }
            }
        }
    }
}
