import AppKit

@main
struct Checks {
    static func main() {
        func display(_ id: UInt32, x: CGFloat, y: CGFloat, bottom: CGFloat = 0) -> Display {
            let frame = CGRect(x: x, y: y, width: 2560, height: 1440)
            let visible = CGRect(x: x, y: y + bottom, width: 2560, height: 1410 - bottom)
            return Display(id: id, frame: frame, visible: visible)
        }
        let main = display(3, x: 0, y: 0, bottom: 58)
        let left = display(2, x: -2560, y: 0)
        let moved = display(2, x: -2560, y: 0, bottom: 58)
        let empty = display(3, x: 0, y: 0)
        let upperLeft = display(2, x: -1815, y: 982)
        let upperRight = display(3, x: 745, y: 982)
        let builtIn = display(1, x: 0, y: 0, bottom: 58)
        func check(_ screens: [Display], _ previous: UInt32?, _ expected: [UInt32]) {
            let host = Display.host(screens, edge: "bottom", previous: previous)
            precondition(screens.map(\.id).filter { $0 != host } == expected)
        }
        check([main,left], nil, [2])
        check([empty,moved], 3, [3])
        check([empty,left], 2, [3])
        check([builtIn,upperLeft,upperRight], 3, [2,3])
        check([main,left], 1, [2])
        check([main], 2, [])
        check([], nil, [])
        let row = Layout(display: upperLeft.frame, apps: 12, items: 2, preferred: 38)
        precondition(row.rect == CGRect(x: -827, y: 987, width: 584, height: 52))
        let small = CGRect(x: 0, y: 0, width: 1024, height: 768)
        precondition(small.contains(Layout(display: small, apps: 50, items: 4, preferred: 64).rect))
        print("Placement checks passed")
    }
}
