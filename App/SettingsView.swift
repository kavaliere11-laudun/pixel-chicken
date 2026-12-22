import SwiftUI
import WidgetKit

struct SettingsView: View {
    @EnvironmentObject private var pass: CoopPass
    @Environment(\.dismiss) private var dismiss

    @State private var country = Store.country
    @State private var celebrateBirthday = Store.birthday != nil
    @State private var birthday = Store.birthday ?? MonthDay(month: 1, day: 1)
    @State private var specialDays = Store.specialDays
    @State private var editing: SpecialDay?
    @State private var showPass = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Country", selection: $country) {
                        ForEach(Country.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.navigationLink)     // (QA: the menu cut "United Kingdom" at the largest text size)
                } header: {
                    Text("Special days")
                } footer: {
                    Text("She celebrates the holidays of this country, like Pancake Day in the UK or the Galette des rois in France. New Year, Valentine's Day, Easter, Halloween and Christmas happen everywhere.")
                }

                Section("Coop Pass") {
                    if pass.owned {
                        Label("Active. Thank you!", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(.green)
                    } else {
                        Button {
                            showPass = true
                        } label: {
                            Label("Unlock Lock Screen widgets, your birthday and special days",
                                  systemImage: "lock.fill")
                        }
                    }
                }

                Section {
                    if pass.owned {
                        Toggle("Celebrate my birthday", isOn: $celebrateBirthday)
                        if celebrateBirthday { MonthDayPicker(value: $birthday) }
                    } else {
                        // (Audrey, 22 Dec 2026: a greyed switch gave no reason.) The same padlock as the special days.
                        Button { showPass = true } label: { Label("Celebrate my birthday", systemImage: "lock.fill") }
                    }
                } header: {
                    Text("Your birthday")
                } footer: {
                    if pass.owned {
                        Text("Balloons, a party hat and confetti all day.")
                    } else {
                        Text("Comes with the Coop Pass: balloons, a party hat and confetti all day.")
                    }
                }

                Section {
                    ForEach(specialDays) { day in
                        Button {
                            editing = day
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(day.name.isEmpty ? String(localized: "Special day") : day.name)
                                    Text(day.date.label).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(String(day.prop.label.suffix(1)))
                            }
                            .foregroundStyle(Color.primary)
                        }
                    }
                    .onDelete { specialDays.remove(atOffsets: $0) }

                    Button {
                        if pass.owned {
                            editing = SpecialDay(name: "", date: MonthDay(month: 1, day: 1), prop: .salmon)
                        } else {
                            showPass = true      // part of the Coop Pass
                        }
                    } label: {
                        Label("Add a special day", systemImage: pass.owned ? "plus" : "lock.fill")
                    }
                } header: {
                    Text("Your special days")
                } footer: {
                    if pass.owned {
                        Text("A birthday, an anniversary… She'll celebrate it every year.")
                    } else {
                        Text("Comes with the Coop Pass: a birthday, an anniversary… She'll celebrate it every year.")
                    }
                }

                Section("About") {
                    Link("Privacy Policy", destination: Links.privacy)
                    Link("Help and contact", destination: Links.support)
                    WeatherAttributionView()
                        .font(.footnote)
                        .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .sheet(item: $editing) { day in
                SpecialDayEditor(day: day) { saved in
                    if let i = specialDays.firstIndex(where: { $0.id == saved.id }) {
                        specialDays[i] = saved
                    } else {
                        specialDays.append(saved)
                    }
                    specialDays.sort { ($0.date.month, $0.date.day) < ($1.date.month, $1.date.day) }
                }
            }
            .sheet(isPresented: $showPass) { CoopPassView() }
            #if DEBUG
            .onAppear {
                if DebugLaunch.screen == "editor" {
                    editing = specialDays.first ?? SpecialDay(name: "", date: MonthDay(month: 1, day: 1), prop: .salmon)
                }
            }
            #endif
            .onChange(of: country) { _, value in Store.country = value; changed() }
            .onChange(of: celebrateBirthday) { _, on in Store.birthday = on ? birthday : nil; changed() }
            .onChange(of: birthday) { _, value in if celebrateBirthday { Store.birthday = value; changed() } }
            .onChange(of: specialDays) { _, value in Store.specialDays = value; changed() }
        }
    }

    private func changed() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}

struct SpecialDayEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var day: SpecialDay
    let onSave: (SpecialDay) -> Void

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name (e.g. Tom's birthday)", text: $day.name, axis: .vertical)   // wraps at large text sizes
                MonthDayPicker(value: $day.date)
                Picker("With her", selection: $day.prop) {
                    ForEach(SpecialProp.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.inline)
            }
            .navigationTitle("Special day")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { onSave(day); dismiss() }
                }
            }
        }
    }
}

/// Day and month only: special days come back every year.
struct MonthDayPicker: View {
    @Binding var value: MonthDay

    private var daysInMonth: Int { MonthDay.daysIn(month: value.month) }

    var body: some View {
        HStack {
            Picker("Day", selection: $value.day) {
                ForEach(1...daysInMonth, id: \.self) { Text("\($0)").tag($0) }
            }
            .labelsHidden()
            Picker("Month", selection: $value.month) {
                ForEach(1...12, id: \.self) { Text(MonthDay.monthNames[$0 - 1]).tag($0) }
            }
            .labelsHidden()
            Spacer()
        }
        .onChange(of: value.month) { _, _ in
            if value.day > daysInMonth { value.day = daysInMonth }
        }
    }
}
