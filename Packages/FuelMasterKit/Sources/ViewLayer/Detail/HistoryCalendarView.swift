import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

struct HistoryCalendarView: View {
    let history: PriceHistory

    @Environment(\.locale) private var locale
    @Environment(\.displayFormat) private var format
    @Environment(\.accentColors) private var accent
    @ScaledMetric(relativeTo: .caption) private var dayHeight = 32
    @State private var monthOverride: Date?
    @State private var selectedDay: Date?

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        calendar.timeZone = HoursText.stationTimeZone
        return calendar
    }

    var body: some View {
        let calendar = calendar
        let readings = history.points.filter { $0.amount != nil }.sorted { $0.day < $1.day }
        let months = Array(Set(readings.compactMap { calendar.dateInterval(of: .month, for: $0.day)?.start })).sorted()
        if let latest = months.last,
           let index = months.firstIndex(of: monthOverride ?? latest) ?? months.indices.last {
            let month = months[index]
            let amounts = Dictionary(readings.compactMap { point in
                point.amount.map { (calendar.startOfDay(for: point.day), $0) }
            }, uniquingKeysWith: { _, latest in latest })
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    monthButton(offset: -1, index: index, months: months)
                    Text(month, format: dateStyle.month(.wide).year())
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .accessibilityAddTraits(.isHeader)
                    monthButton(offset: 1, index: index, months: months)
                }
                monthGrid(month, calendar: calendar, amounts: amounts)
                priceScale
                if let day = selectedDay, let amount = amounts[day], calendar.isDate(day, equalTo: month, toGranularity: .month) {
                    dayDetails(day, amount: amount, readings: readings)
                }
            }
        } else {
            Text("No hay precios registrados.", bundle: .module)
                .font(.caption)
                .foregroundStyle(ColorTokens.textSecondary)
        }
    }

    private func monthButton(offset: Int, index: Int, months: [Date]) -> some View {
        let target = index + offset
        return Button {
            guard months.indices.contains(target) else { return }
            monthOverride = months[target]
            selectedDay = nil
        } label: {
            Image(systemName: offset < 0 ? "chevron.backward" : "chevron.forward")
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!months.indices.contains(target))
        .accessibilityLabel(offset < 0 ? Text("Mes anterior", bundle: .module) : Text("Mes siguiente", bundle: .module))
    }

    private func monthGrid(_ month: Date, calendar: Calendar, amounts: [Date: Decimal]) -> some View {
        let weekdays = calendar.veryShortStandaloneWeekdaySymbols
        let leading = (calendar.component(.weekday, from: month) - calendar.firstWeekday + 7) % 7
        let days = calendar.range(of: .day, in: .month, for: month)?.count ?? 0

        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 0), spacing: 4), count: 7), spacing: 4) {
            ForEach(0..<7) { index in
                Text(verbatim: weekdays[(calendar.firstWeekday - 1 + index) % 7])
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .accessibilityHidden(true)
            }
            ForEach(0..<(leading + days), id: \.self) { slot in
                if slot >= leading, let day = calendar.date(byAdding: .day, value: slot - leading, to: month) {
                    dayCell(day, number: slot - leading + 1, amount: amounts[day])
                } else {
                    Color.clear.accessibilityHidden(true)
                }
            }
        }
    }

    @ViewBuilder private func dayCell(_ day: Date, number: Int, amount: Decimal?) -> some View {
        if let amount {
            Button { selectedDay = day } label: {
                dayNumber(number)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .background(priceTint(amount), in: .rect(cornerRadius: 6))
                    .overlay {
                        if selectedDay == day {
                            RoundedRectangle(cornerRadius: 6).strokeBorder(accent.tint, lineWidth: 2)
                        }
                    }
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(day, format: dateStyle.weekday(.wide).day().month(.wide)))
            .accessibilityValue(Text(verbatim: priceText(amount)))
            .accessibilityAddTraits(selectedDay == day ? .isSelected : [])
        } else {
            dayNumber(number)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityHidden(true)
        }
    }

    private func dayNumber(_ number: Int) -> some View {
        Text(number, format: .number)
            .font(.caption.monospacedDigit())
            .frame(maxWidth: .infinity, minHeight: dayHeight)
    }

    @ViewBuilder private var priceScale: some View {
        if let low = history.minimum, let high = history.maximum, low != high {
            HStack(spacing: 8) {
                Text(verbatim: format.price(low))
                Capsule().fill(LinearGradient(colors: [priceTint(low), priceTint(high)], startPoint: .leading, endPoint: .trailing))
                    .frame(maxWidth: 72)
                    .frame(height: 5)
                    .accessibilityHidden(true)
                Text(verbatim: priceText(high))
            }
            .font(.caption2.monospacedDigit())
            .foregroundStyle(ColorTokens.textSecondary)
            .accessibilityElement(children: .combine)
        }
    }

    private func dayDetails(_ day: Date, amount: Decimal, readings: [HistoryPoint]) -> some View {
        let previous = readings.last { $0.day < day }.flatMap(\.amount)
        return VStack(alignment: .leading, spacing: 4) {
            Text(day, format: dateStyle.weekday(.wide).day().month(.wide))
                .font(.subheadline.weight(.semibold))
            Text(verbatim: priceText(amount)).font(.subheadline.monospacedDigit())
            if let previous {
                let difference = amount - previous
                let delta = difference.formatted(.number.sign(strategy: .always(includingZero: false))
                    .precision(.fractionLength(3)).locale(format.locale))
                Text("\(delta) \(unit) respecto al último precio registrado", bundle: .module)
                    .font(.caption)
                    .foregroundStyle(ColorTokens.pageCellSecondary)
            }
        }
        .foregroundStyle(ColorTokens.textPrimary)
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.pageCell, in: .rect(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }

    private var dateStyle: Date.FormatStyle {
        Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
    }

    private var unit: String { history.product.unit == .litre ? "€/L" : "€/kg" }

    private func priceText(_ amount: Decimal) -> String { "\(format.price(amount)) \(unit)" }

    private func priceTint(_ amount: Decimal) -> Color {
        guard let low = history.minimum, let high = history.maximum, low != high else {
            return accent.fill.opacity(0.25)
        }
        let rank = NSDecimalNumber(decimal: (amount - low) / (high - low)).doubleValue
        return accent.fill.opacity(0.16 + rank * 0.30)
    }
}
