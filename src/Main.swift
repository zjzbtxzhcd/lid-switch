import SwiftUI
import AppKit

@MainActor
final class Controller: ObservableObject {
    @Published private(set) var state: Mode?
    @Published private(set) var busy = false
    @Published private(set) var message = ""
    @Published private(set) var alert = false
    @Published private(set) var checked: Date?
    private let power: Power
    init(power: Power = .system, preview: Mode? = nil) {
        self.power = power
        self.state = preview
        if preview != nil { checked = Date() }
    }
    func refresh(clear: Bool = false) {
        guard !busy else { return }
        if clear { message = ""; alert = false }
        busy = true
        let power = self.power
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let mode = power.read()
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                if self.state != mode { self.message = ""; self.alert = false }
                self.state = mode
                self.checked = Date()
                self.busy = false
            }
        }
    }
    func choose(_ target: Mode) {
        guard !busy, let current = state, current != target else { return }
        busy = true
        message = "等待 macOS 管理员授权…"
        alert = false
        let power = self.power
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let (mode, result) = power.change(from: current, to: target)
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.state = mode
                self.message = result.notice
                self.alert = [.denied, .unreadable, .unconfirmed, .stale].contains(result)
                self.checked = Date()
                self.busy = false
            }
        }
    }
}

private struct Horizon: View {
    let awake: Bool
    @Environment(\.accessibilityReduceMotion) var reduce
    var body: some View {
        ZStack {
            LinearGradient(colors: awake ? [Color(red:0.04,green:0.25,blue:0.57), Color(red:0.13,green:0.62,blue:0.90), Color(red:0.99,green:0.77,blue:0.48)] : [Color(red:0.035,green:0.08,blue:0.20),Color(red:0.07,green:0.21,blue:0.48),Color(red:0.25,green:0.44,blue:0.80)], startPoint:.topLeading, endPoint:.bottomTrailing)
            Canvas { context, size in
                let c = CGPoint(x:size.width*0.5, y:size.height*0.59)
                for i in 0..<60 {
                    let x = Double((i*163+28)%419)/419 * size.width
                    let y = Double((i*71+5)%149)/149 * size.height
                    let r = CGFloat(i%5==0 ? 2.4 : 1.3)
                    context.fill(Path(ellipseIn:CGRect(x:x,y:y,width:r,height:r)), with:.color(.white.opacity(awake ? 0.24 : 0.63)))
                }
                for i in 0..<6 {
                    let w = 182.0+CGFloat(i)*62
                    context.stroke(Path(ellipseIn:CGRect(x:c.x-w/2,y:c.y-w*0.13+14,width:w,height:w*0.26)),with:.color(.white.opacity(0.32-Double(i)*0.035)),lineWidth:0.75)
                }
            }
            VStack(spacing: 4) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9).fill(.black.opacity(0.87))
                    RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.88),lineWidth:2)
                    RoundedRectangle(cornerRadius: 6).fill(LinearGradient(colors:awake ? [.orange,.pink.opacity(0.79),.indigo] : [.blue.opacity(0.65),.indigo.opacity(0.74),.black.opacity(0.88)],startPoint:.bottomLeading,endPoint:.topTrailing)).padding(4)
                    Image(systemName:awake ? "sun.max.fill" : "moon.stars.fill")
                        .font(.system(size:32,weight:.medium)).foregroundColor(.white)
                        .shadow(color:.white.opacity(0.55),radius:10)
                }.frame(width:120,height:76).rotation3DEffect(.degrees(awake ? 4 : -23),axis:(x:1,y:0,z:0),anchor:.bottom,perspective:0.46)
                Capsule().fill(LinearGradient(colors:[.white,.gray,.white],startPoint:.leading,endPoint:.trailing))
                    .frame(width:148,height:5).overlay(Capsule().fill(.black.opacity(0.44)).frame(width:24,height:2),alignment:.top)
            }.offset(y:-4).shadow(color:.black.opacity(0.25),radius:12,y:10)
        }.frame(height:158).clipShape(RoundedRectangle(cornerRadius:20,style:.continuous))
            .animation(reduce ? nil : .easeInOut(duration:0.42),value:awake).accessibilityHidden(true)
    }
}

struct MainView: View {
    @ObservedObject var model: Controller
    @Environment(\.colorScheme) private var colors
    private var awake: Bool { model.state == .awake }

    func choice(_ mode: Mode, _ icon: String, _ title: String) -> some View {
        let selected = model.state == mode
        return Button { model.choose(mode) } label: {
            VStack(spacing: 7) {
                Image(systemName:icon).font(.system(size:20,weight:.medium))
                Text(title).font(.system(size:14,weight:.semibold))
            }
            .frame(maxWidth:.infinity,minHeight:74)
            .foregroundColor(selected ? .white : .primary)
            .background(RoundedRectangle(cornerRadius:15,style:.continuous)
                .fill(selected ? Color(red:0.08,green:0.36,blue:0.86) : Color.primary.opacity(0.05)))
            .overlay(alignment:.topTrailing) {
                if selected {
                    Image(systemName:"checkmark.circle.fill").font(.system(size:14))
                        .foregroundColor(.white).padding(9)
                }
            }.contentShape(Rectangle())
        }.buttonStyle(.plain).disabled(model.busy || model.state == nil)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityValue(selected ? "已选" : "未选")
    }

    var body: some View {
        VStack(alignment:.leading,spacing:17) {
            HStack {
                Text("合盖开关").font(.system(size:20,weight:.bold))
                Spacer()
                if model.busy { ProgressView().controlSize(.small) }
                Button { model.refresh(clear:true) } label: {
                    Image(systemName:"arrow.clockwise").font(.system(size:14,weight:.medium)).frame(width:28,height:28)
                }.buttonStyle(.plain).help("刷新状态  ⌘R").accessibilityLabel("刷新状态")
                    .keyboardShortcut("r",modifiers:.command).disabled(model.busy)
            }
            Horizon(awake:awake)
            VStack(alignment:.leading,spacing:6) {
                HStack(spacing:7) {
                    Circle().fill(model.state == nil ? Color.orange : awake ? Color.green : Color.blue).frame(width:8,height:8)
                    Text(model.state?.label ?? (model.checked == nil ? "正在读取…" : "暂时无法读取")).font(.system(size:18,weight:.semibold))
                    Spacer()
                    if let date = model.checked {
                        Text(date,style:.time).font(.system(size:11).monospacedDigit()).foregroundStyle(.secondary)
                    }
                }
                Text(model.state == nil ? "请刷新重试。状态未知时不会更改设置。" : awake ? "整机休眠已禁用，退出应用后仍会保持运行。" : "由 macOS 决定何时休眠，外接显示器时可能继续运行。")
                    .font(.system(size:13)).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            }
            HStack(spacing:10) {
                choice(.normal,"moon.zzz","恢复系统休眠")
                choice(.awake,"sun.max","合盖保持运行")
            }
            HStack(alignment:.top,spacing:10) {
                Image(systemName:awake ? "exclamationmark.triangle.fill" : "info.circle.fill")
                    .foregroundColor(awake ? .orange : .secondary)
                VStack(alignment:.leading,spacing:5) {
                    Text("同时影响电池和接电模式，屏幕仍可熄灭。")
                    Text("保持运行会持续耗电、发热。装包前请恢复系统休眠。").fontWeight(awake ? .medium : .regular)
                }.fixedSize(horizontal:false,vertical:true)
            }.font(.system(size:12.5)).padding(12).frame(maxWidth:.infinity,alignment:.leading)
                .background(RoundedRectangle(cornerRadius:13).fill(awake ? Color.orange.opacity(0.12) : Color.primary.opacity(0.045)))
            HStack(spacing:6) {
                Image(systemName:model.alert ? "exclamationmark.circle" : "lock.shield")
                Text(model.message.isEmpty ? "切换需 macOS 管理员授权" : model.message).lineLimit(2)
                Spacer()
                Text("ajun.ai").fontWeight(.semibold)
            }.font(.system(size:11.5)).foregroundColor(model.alert ? .orange : .secondary)
        }.padding(.horizontal,24).padding(.bottom,24).padding(.top,14)
            .frame(width:450)
            .background(colors == .dark ? Color(white:0.105) : Color(red:0.978, green:0.982, blue:0.99))
    }
}

#if !RENDER_PREVIEW
@main struct LidSwitch: App {
    @StateObject private var model = Controller()
    @Environment(\.scenePhase) private var scenePhase
    var body: some Scene {
        Window("合盖开关",id:"switch") {
            MainView(model:model)
                .onAppear { model.refresh() }
                .onChange(of: scenePhase) { phase in if phase == .active { model.refresh() } }
                .onReceive(Timer.publish(every:30,on:.main,in:.common).autoconnect()) { _ in
                    if NSApp.isActive && !model.busy { model.refresh() }
                }
        }
        .windowResizability(.contentSize).windowStyle(.hiddenTitleBar)
        .commands { CommandGroup(replacing: .newItem) { } }
    }
}
#endif
