pragma Singleton

import QtQuick
import Quickshell

import qs.services

// Forecast from open-meteo.com for the town in local.json. Asks nothing until a
// town is set.
Singleton {
    id: root

    property var now: null   // { temperature, feels, wind, code, day }
    property var days: []    // [{ date, code, high, low, rain }]; rain is a chance in percent
    property string problem: ""
    property date fetched: new Date(0)

    property var places: []  // search results for Settings
    property string searchProblem: ""

    readonly property string unit: Config.weather.fahrenheit ? "°F" : "°C"

    function describe(code) {
        if (code === 0) return "Clear"
        if (code <= 2) return "Partly cloudy"
        if (code === 3) return "Cloudy"
        if (code <= 48) return "Fog"
        if (code <= 57) return "Drizzle"
        if (code <= 67) return "Rain"
        if (code <= 77) return "Snow"
        if (code <= 82) return "Showers"
        if (code <= 86) return "Snow showers"
        return "Thunderstorm"
    }

    function iconFor(code, day) {
        if (code === 0) return day ? "sun" : "moon"
        if (code <= 2) return day ? "cloud-sun" : "cloud"
        if (code === 3) return "cloud"
        if (code <= 48) return "cloud-fog"
        if (code <= 67 || (code >= 80 && code <= 82)) return "cloud-rain"
        if (code <= 77 || code <= 86) return "cloud-snow"
        return "cloud-lightning"
    }

    function get(url, done) {
        const request = new XMLHttpRequest()
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE) {
                return
            }
            let answer = null
            try {
                answer = request.status === 200 ? JSON.parse(request.responseText) : null
            } catch (error) {
                answer = null
            }
            done(answer)
        }
        request.open("GET", url)
        request.send()
    }

    // Called by whatever shows the weather
    function refresh(force) {
        if (!Local.hasPlace || (!force && Date.now() - fetched.getTime() < 30 * 60000)) {
            return
        }
        const units = Config.weather.fahrenheit ? "&temperature_unit=fahrenheit&wind_speed_unit=mph" : ""
        get(`https://api.open-meteo.com/v1/forecast?latitude=${Local.place.latitude}&longitude=${Local.place.longitude}`
            + "&current=temperature_2m,apparent_temperature,wind_speed_10m,weather_code,is_day"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&forecast_days=5&timezone=auto" + units, answer => {
            if (!answer || !answer.current || !answer.daily) {
                problem = "Could not get the weather"
                return
            }
            problem = ""
            fetched = new Date()
            // First, because what shows "now" may also need today's forecast
            days = answer.daily.time.map((date, i) => ({
                date: new Date(date + "T12:00"),
                code: answer.daily.weather_code[i],
                high: Math.round(answer.daily.temperature_2m_max[i]),
                low: Math.round(answer.daily.temperature_2m_min[i]),
                rain: Math.round((answer.daily.precipitation_probability_max || [])[i] || 0)
            }))
            now = {
                temperature: Math.round(answer.current.temperature_2m),
                feels: Math.round(answer.current.apparent_temperature),
                wind: Math.round(answer.current.wind_speed_10m) + " " + answer.current_units.wind_speed_10m,
                code: answer.current.weather_code,
                day: answer.current.is_day === 1
            }
        })
    }

    function search(name) {
        places = []
        searchProblem = ""
        if (name === "") {
            return
        }
        get(`https://geocoding-api.open-meteo.com/v1/search?count=5&name=${encodeURIComponent(name)}`, answer => {
            const found = answer && answer.results || []
            searchProblem = !answer ? "Could not search right now" : found.length === 0 ? "No town with that name" : ""
            places = found.map(p => ({
                label: [p.name, p.admin1, p.country].filter(part => part).join(", "),
                name: p.name, latitude: p.latitude, longitude: p.longitude
            }))
        })
    }

    function choose(place) {
        Local.setPlace(place.name, place.latitude, place.longitude)
        places = []
        now = null
        days = []
        refresh(true)
    }

    Connections {
        target: Config.weather

        function onFahrenheitChanged() {
            root.refresh(true)
        }
    }
}
