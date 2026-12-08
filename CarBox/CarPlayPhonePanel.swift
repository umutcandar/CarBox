import SwiftUI

/// Telefondaki CarPlay durum kartı: araç bağlantısı, park kapısı ve "Park hâlindeyim" onayı.
struct CarPlayPhonePanel: View {
    @ObservedObject private var session = CarSession.shared
    @ObservedObject private var gate = ParkingGate.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(session.isCarConnected ? "CarPlay bağlı" : "CarPlay bağlı değil",
                  systemImage: session.isCarConnected ? "car.fill" : "car")
                .font(.headline)
                .foregroundStyle(session.isCarConnected ? .green : .secondary)

            if !session.carScreenDescription.isEmpty {
                Text("Araç ekranı: \(session.carScreenDescription)")
                    .font(.footnote).foregroundStyle(.secondary)
            }

            HStack(spacing: 6) {
                Image(systemName: gate.isContentAllowed ? "checkmark.shield.fill" : "lock.fill")
                Text(gate.isContentAllowed ? "Araç ekranında içerik açık" : "Sürüş sırasında video kapalı")
            }
            .font(.subheadline.bold())
            .foregroundStyle(gate.isContentAllowed ? .green : .orange)

            if let reason = gate.blockReason {
                Text(reason.message).font(.footnote).foregroundStyle(.secondary)
            }

            Text(speedText).font(.footnote).foregroundStyle(.secondary)

            if gate.userConfirmedParked {
                Button(role: .destructive) {
                    gate.revokeConfirmation()
                } label: {
                    Label("Park onayını kaldır", systemImage: "xmark.circle")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
            } else {
                Button {
                    gate.confirmParked()
                } label: {
                    Label("Park hâlindeyim", systemImage: "parkingsign.circle.fill")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
            }

            Text("Onay; araç hareket edince, CarPlay bağlantısı kopunca veya konum doğrulanamayınca geçersiz olur. Araç ekranında arama ve giriş için telefonu kullan.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
        .onAppear { gate.start() }
    }

    private var speedText: String {
        guard let speed = gate.lastSpeedKmh else { return "Hız: ölçülemiyor" }
        return String(format: "Hız: %.1f km/sa", speed)
    }
}
