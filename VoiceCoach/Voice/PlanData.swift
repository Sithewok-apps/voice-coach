import Foundation

/// The 21-day plan as static data. Each day has 3–4 drills and takes about five minutes.
/// Targets rise by week: 60 in week 1, 70 in week 2, 80 in week 3.
enum PlanData {
    static func build() -> [PlanDay] {
        var rows: [(title: String, drills: [Drill])] = []
        func add(_ title: String, _ drills: [Drill]) { rows.append((title: title, drills: drills)) }
        typealias K = DrillKit

        // Week 1: foundations.
        add("Find your breath", [K.breathing(), K.paced(0), K.articulation(0)])
        add("Steady pace", [K.breathing(), K.paced(1), K.pause(0), K.articulation(1)])
        add("The power of the pause", [K.breathing(), K.pause(1), K.talk(0)])
        add("Wake up your pitch", [K.breathing(), K.glide(), K.emphasis(0), K.paced(2)])
        add("Crisp words", [K.breathing(), K.articulation(2), K.articulation(3), K.paced(3)])
        add("Swap \"um\" for silence", [K.breathing(), K.pause(2), K.talk(1), K.talk(2)])
        add("Week 1 review", [K.breathing(), K.paced(4), K.emphasis(1), K.talk(3)])

        // Week 2: control.
        add("Pace under pressure", [K.breathing(), K.paced(5), K.talk(4), K.articulation(4)])
        add("Pauses that land", [K.breathing(), K.pause(3), K.paced(0), K.talk(5)])
        add("Colour in your voice", [K.breathing(), K.glide(), K.emphasis(2), K.talk(6)])
        add("Clear endings", [K.breathing(), K.articulation(5), K.paced(1), K.articulation(6)])
        add("Think, then speak", [K.breathing(), K.pause(0), K.talk(0), K.talk(1)])
        add("Even energy", [K.breathing(), K.paced(2), K.pause(1), K.emphasis(0)])
        add("Week 2 review", [K.breathing(), K.paced(3), K.emphasis(1), K.talk(2)])

        // Week 3: polish.
        add("Open strong", [K.breathing(), K.paced(4), K.emphasis(2), K.talk(3)])
        add("Slow is smooth", [K.breathing(), K.pause(2), K.paced(5), K.articulation(0)])
        add("Tell a story", [K.breathing(), K.glide(), K.talk(4), K.talk(5)])
        add("Precision day", [K.breathing(), K.articulation(1), K.articulation(2), K.paced(0)])
        add("No fillers", [K.breathing(), K.pause(3), K.talk(6), K.talk(0)])
        add("Put it together", [K.breathing(), K.paced(1), K.emphasis(0), K.talk(1)])
        add("Final review", [K.breathing(), K.paced(2), K.pause(0), K.talk(2)])

        var days: [PlanDay] = []
        for (offset, row) in rows.enumerated() {
            let number = offset + 1
            let target = number <= 7 ? 60 : (number <= 14 ? 70 : 80)
            var drills: [Drill] = []
            for (index, drill) in row.drills.enumerated() {
                drills.append(drill.placed(day: number, index: index, target: target))
            }
            days.append(PlanDay(number: number, title: row.title, drills: drills))
        }
        return days
    }
}
