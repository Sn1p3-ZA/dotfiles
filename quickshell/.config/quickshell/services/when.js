.pragma library

// Reads a moment typed by hand, such as "in 20 min", "15:30", "tomorrow 9",
// "fri 2pm", "next week" or "28 dec 10:00". Returns milliseconds, or 0 when it is
// not understood or has passed. A day without a time means 09:00.

const days = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]
const months = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]
const dayWord = /\b(?:next |this )?(sun(?:day)?|mon(?:day)?|tue(?:s|sday)?|wed(?:nesday)?|thu(?:r|rs|rsday)?|fri(?:day)?|sat(?:urday)?)\b/
const monthWord = "(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sept?(?:ember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)"

function parse(typed, now) {
    let text = typed.toLowerCase().replace(/[,\s]+/g, " ").trim()
    if (text === "") {
        return 0
    }

    const ahead = /^(?:in )?(\d+(?:\.\d+)?|an?) ?(m|mins?|minutes?|h|hrs?|hours?|d|days?|w|weeks?)$/.exec(text)
    if (ahead) {
        const count = /^a/.test(ahead[1]) ? 1 : Number(ahead[1])
        const unit = ahead[2][0]
        if (unit === "d" || unit === "w") {
            // By the calendar, so the hour stays the same when the clocks change
            const then = new Date(now)
            then.setDate(then.getDate() + Math.round(count * (unit === "w" ? 7 : 1)))
            return whole(then, now)
        }
        return whole(new Date(now.getTime() + count * (unit === "h" ? 60 : 1) * 60000), now)
    }

    // Takes the day out of the text; what is left has to be the time
    let day = null
    let weekday = false
    let noYear = false
    let evening = false
    const take = (pattern, use) => {
        const match = day === null && pattern.exec(text)
        if (match) {
            day = use(match)
            text = (text.slice(0, match.index) + " " + text.slice(match.index + match[0].length)).replace(/ +/g, " ").trim()
        }
    }
    const from = count => new Date(now.getFullYear(), now.getMonth(), now.getDate() + count)
    const date = (year, month, number) => {
        const made = new Date(year ? Number(year) : now.getFullYear(), month, Number(number))
        noYear = !year
        return made.getMonth() === month ? made : undefined // 31 feb
    }

    take(/\b(\d{4})-(\d{1,2})-(\d{1,2})\b/, m => date(m[1], m[2] - 1, m[3]))
    take(new RegExp("\\b(\\d{1,2})(?:st|nd|rd|th)? " + monthWord + "(?: (\\d{4}))?\\b"), m => date(m[3], months.indexOf(m[2].slice(0, 3)), m[1]))
    take(new RegExp("\\b" + monthWord + " (\\d{1,2})(?:st|nd|rd|th)?(?![:\\w])(?: (\\d{4})\\b)?"), m => date(m[3], months.indexOf(m[1].slice(0, 3)), m[2]))
    take(/\bnext week\b/, () => from((8 - now.getDay()) % 7 || 7))
    take(/\b(?:tomorrow|tmr)\b/, () => from(1))
    take(/\btoday\b/, () => from(0))
    take(/\btonight\b/, () => {
        evening = true
        return from(0)
    })
    take(dayWord, m => {
        weekday = true
        return from((days.indexOf(m[1].slice(0, 3)) - now.getDay() + 7) % 7)
    })
    if (day === undefined) {
        return 0
    }

    text = text.replace(/\b(at|on)\b/g, "").trim()
    let hour = evening ? 19 : 9
    let minute = 0
    if (text !== "") {
        const time = /^(\d{1,2})(?::(\d{2}))? ?(am|pm)?$/.exec(text)
        if (!time) {
            return 0
        }
        hour = Number(time[1])
        minute = Number(time[2] || 0)
        if (time[3]) {
            if (hour < 1 || hour > 12) {
                return 0
            }
            hour = hour % 12 + (time[3] === "pm" ? 12 : 0)
        } else if (evening && hour < 12) {
            hour += 12
        }
        if (hour > 23 || minute > 59) {
            return 0
        }
    }

    const then = day || from(0)
    then.setHours(hour, minute)
    if (then <= now) {
        if (day === null) {
            then.setDate(then.getDate() + 1) // the time has passed today
        } else if (weekday) {
            then.setDate(then.getDate() + 7)
        } else if (noYear) {
            then.setFullYear(then.getFullYear() + 1)
        }
    }
    return whole(then, now)
}

// To the minute, because reminders are checked once a minute
function whole(then, now) {
    then.setSeconds(0, 0)
    return then > now ? then.getTime() : 0
}
