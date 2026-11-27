import SwiftUI

@main
struct TuSkEerApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @State private var s = TSettings.load()
    @State private var testText = ""

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("الاسكريبت (كل سطر جملة)")) {
                    TextEditor(text: $s.script)
                        .frame(minHeight: 150)
                        .multilineTextAlignment(.trailing)
                        .environment(\.layoutDirection, .rightToLeft)
                    Text("\(s.sentences.count) جملة")
                        .font(.footnote).foregroundColor(.secondary)
                }
                Section(header: Text("التشغيل")) {
                    HStack {
                        Text("كلمة التشغيل / الإيقاف")
                        Spacer()
                        TextField("شغل", text: $s.trigger)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 120)
                    }
                    Toggle("إرسال تلقائي بعد كل جملة (Return)", isOn: $s.autoSend)
                    Stepper("تأخير بين الجمل: \(s.betweenMs) ms", value: $s.betweenMs, in: 0...5000, step: 100)
                }
                Section(header: Text("السرعة")) {
                    Text("سرعة الكتابة: \(s.delayMs) ms لكل حرف")
                    Slider(value: Binding(get: { Double(s.delayMs) }, set: { s.delayMs = Int($0) }),
                           in: 0...1000, step: 5)
                    Toggle("لصق الحرف المكرر دفعة واحدة", isOn: $s.repeatEnabled)
                    Stepper("من \(s.repeatThreshold) حروف متكررة", value: $s.repeatThreshold, in: 2...50)
                }
                Section(header: Text("نص يضاف بعد كل جملة")) {
                    Toggle("تفعيل", isOn: $s.appendEnabled)
                    TextField("نص", text: $s.appendText)
                }
                Section(header: Text("التفعيل")) {
                    Text("الاعدادات > عام > لوحة المفاتيح > لوحات المفاتيح > اضافة لوحة مفاتيح جديدة > TuSkEer. بعدها في اي تطبيق اضغط على 🌐 لتغيير الكيبورد. اكتب كلمة التشغيل للبدء، واكتبها مرة ثانية للايقاف المؤقت بعد انتهاء الجملة الحالية.")
                        .font(.footnote)
                    TextField("جرب هنا", text: $testText)
                }
            }
            .navigationTitle("TuSkEer")
            .onChange(of: s.script) { _ in s.save() }
            .onChange(of: s.delayMs) { _ in s.save() }
            .onChange(of: s.repeatEnabled) { _ in s.save() }
            .onChange(of: s.repeatThreshold) { _ in s.save() }
            .onChange(of: s.autoSend) { _ in s.save() }
            .onChange(of: s.appendEnabled) { _ in s.save() }
            .onChange(of: s.appendText) { _ in s.save() }
            .onChange(of: s.betweenMs) { _ in s.save() }
            .onChange(of: s.trigger) { _ in s.save() }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}
