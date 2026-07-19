import SwiftUI

struct ScheduleView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showWeek = true
    @State private var selectedDay = Calendar.current.startOfDay(for: Date())

    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = Station.timeZone
        return value
    }

    private var days: [Date] {
        let first = calendar.startOfDay(for: Date())
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: first) }
    }

    private var filteredEvents: [ScheduleEvent] {
        showWeek ? model.schedule : model.schedule.filter { calendar.isDate($0.startDate, inSameDayAs: selectedDay) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                BrandHeader()
                RadioPanel {
                    VStack(spacing: 15) {
                        SectionTitle(symbol: "calendar", title: "Weekly schedule")
                        Picker("Schedule view", selection: $showWeek) {
                            Text("Full week").tag(true)
                            Text("Daily").tag(false)
                        }
                        .pickerStyle(.segmented)

                        if !showWeek { dayStrip }

                        if model.isLoadingSchedule && model.schedule.isEmpty {
                            ProgressView("Loading schedule…")
                                .tint(RadioTheme.orange)
                                .frame(maxWidth: .infinity, minHeight: 260)
                        } else if filteredEvents.isEmpty {
                            ContentUnavailableView("No shows scheduled", systemImage: "calendar.badge.exclamationmark")
                                .frame(minHeight: 260)
                        } else {
                            LazyVStack(spacing: 10) {
                                ForEach(filteredEvents) { event in
                                    ScheduleRow(event: event, showDay: showWeek)
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .toolbar(.hidden, for: .navigationBar)
        .refreshable { await model.refreshSchedule() }
    }

    private var dayStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(days, id: \.self) { day in
                    Button {
                        selectedDay = day
                    } label: {
                        VStack(spacing: 3) {
                            Text(day.formatted(.dateTime.weekday(.abbreviated))).font(.caption2.bold())
                            Text(day.formatted(.dateTime.day())).font(.headline)
                        }
                        .frame(width: 48, height: 52)
                        .foregroundStyle(calendar.isDate(day, inSameDayAs: selectedDay) ? .black : .white)
                        .background(calendar.isDate(day, inSameDayAs: selectedDay) ? RadioTheme.orange : .white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
        }
    }
}

private struct ScheduleRow: View {
    let event: ScheduleEvent
    let showDay: Bool

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                if showDay {
                    Text(event.startDate.formatted(.dateTime.weekday(.abbreviated)))
                        .font(.caption2.bold())
                        .foregroundStyle(RadioTheme.blue)
                }
                Text(event.startDate.formatted(date: .omitted, time: .shortened))
                    .font(.caption.bold())
                    .foregroundStyle(RadioTheme.orange)
            }
            .frame(width: 70, alignment: .leading)

            Rectangle().fill(RadioTheme.orange.opacity(0.42)).frame(width: 2, height: 42)

            VStack(alignment: .leading, spacing: 4) {
                Text(event.title).font(.subheadline.bold()).lineLimit(2)
                if let host = event.host {
                    Text("with \(host)").font(.caption).foregroundStyle(RadioTheme.muted)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(13)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.08)))
    }
}

