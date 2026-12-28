.pragma library

// Stored presets are per widget, not playback or provider settings.
var defaults = {
    "kineticEnabled": true,
    "fontFamily": "sans-serif",
    "fontSize": 44,
    "bold": true,
    "italic": false,
    "letterSpacing": 0,
    "sizeVariation": 80,
    "verticalVariation": 65,
    "wordTilt": 55,
    "wordSpacing": 52,
    "lineGap": 10,
    "phraseMode": 0,
    "rowTilt": 0,
    "stairStep": 0,
    "sidewaysChance": 0,
    "sidewaysMaxLetters": 3,
    "colorMode": 1,
    "textColor": "#FFFFFF",
    "accentColor": "#A78BFA",
    "palette": "#A78BFA, #F7A8DB, #FACD86, #9CD9FF, #99D6B2",
    "textOpacity": 100,
    "textEffect": 0,
    "shadowColor": "#181818",
    "introUnit": 0,
    "introMode": 2,
    "introDuration": 750,
    "introLinePercent": 0,
    "introStagger": 82,
    "introEase": 1,
    "reverseIntro": false,
    "animationDistance": 16,
    "fitTiming": true,
    "idleMode": 2,
    "motionIntensity": 80,
    "idleIntensityBpmResponse": 0,
    "idleDistance": 7,
    "idlePeriod": 2300,
    "exitUnit": 0,
    "exitMode": 0,
    "exitDuration": 320,
    "exitBpmResponse": 0,
    "exitStagger": 38,
    "reverseExit": true,
    "overlapTransitions": true,
    "positionMode": 9,
    "lineAlign": 0,
    "customX": 50,
    "customY": 50,
    "travel": 100,
    "edgePadding": 20,
    "lineWidth": 78,
    "catEnabled": false,
    "catStyle": 0,
    "catSize": 88,
    "catX": 100,
    "catY": 100,
    "catBpm": 120,
    "catOffset": 0,
    "catOpacity": 100,
    "catHideOnPause": false,
    "catWrapText": false,
    "catWrapPadding": 4,
    "catAutoBeat": false,
    "richTiming": true
}
var limits = {
    "catStyle": [
        0,
        1
    ],
    "catSize": [
        24,
        240
    ],
    "catOpacity": [
        10,
        100
    ],
    "catX": [
        0,
        100
    ],
    "catY": [
        0,
        100
    ],
    "catWrapPadding": [
        0,
        50
    ],
    "catBpm": [
        40,
        240
    ],
    "catOffset": [
        -1000,
        1000
    ],
    "introMode": [
        0,
        8
    ],
    "introUnit": [
        0,
        2
    ],
    "introDuration": [
        50,
        3000
    ],
    "introLinePercent": [
        0,
        100
    ],
    "introStagger": [
        0,
        94
    ],
    "introEase": [
        0,
        3
    ],
    "animationDistance": [
        0,
        70
    ],
    "idleMode": [
        0,
        7
    ],
    "motionIntensity": [
        0,
        100
    ],
    "idleIntensityBpmResponse": [
        -200,
        200
    ],
    "idleDistance": [
        0,
        30
    ],
    "idlePeriod": [
        300,
        7000
    ],
    "exitMode": [
        0,
        8
    ],
    "exitUnit": [
        0,
        2
    ],
    "exitDuration": [
        50,
        2200
    ],
    "exitBpmResponse": [
        -200,
        200
    ],
    "exitStagger": [
        0,
        94
    ],
    "colorMode": [
        0,
        7
    ],
    "textOpacity": [
        10,
        100
    ],
    "textEffect": [
        0,
        3
    ],
    "fontSize": [
        12,
        160
    ],
    "letterSpacing": [
        -3,
        12
    ],
    "sizeVariation": [
        0,
        100
    ],
    "verticalVariation": [
        0,
        100
    ],
    "wordTilt": [
        0,
        100
    ],
    "positionMode": [
        0,
        14
    ],
    "customX": [
        0,
        100
    ],
    "customY": [
        0,
        100
    ],
    "travel": [
        0,
        100
    ],
    "edgePadding": [
        0,
        100
    ],
    "lineWidth": [
        15,
        100
    ],
    "lineAlign": [
        0,
        2
    ],
    "phraseMode": [
        0,
        3
    ],
    "wordSpacing": [
        0,
        200
    ],
    "lineGap": [
        0,
        100
    ],
    "rowTilt": [
        0,
        20
    ],
    "stairStep": [
        0,
        60
    ],
    "sidewaysChance": [
        0,
        100
    ],
    "sidewaysMaxLetters": [
        2,
        5
    ]
}
var factories = [
    {
        "name": "Midnight Pulse",
        "description": "Soft violet highlights, floating words and cinematic motion.",
        "values": {
            "fontSize": 46,
            "sizeVariation": 80,
            "verticalVariation": 60,
            "wordTilt": 45,
            "colorMode": 1,
            "textColor": "#F9F5FF",
            "accentColor": "#B8A1FF",
            "introMode": 2,
            "introLinePercent": 35,
            "idleMode": 2,
            "motionIntensity": 55,
            "idleIntensityBpmResponse": 75,
            "idleDistance": 8,
            "idlePeriod": 2400,
            "exitMode": 1,
            "exitDuration": 420,
            "exitBpmResponse": -50,
            "positionMode": 9,
            "phraseMode": 1,
            "rowTilt": 5,
            "lineWidth": 70
        }
    },
    {
        "name": "Neon Drift",
        "description": "Electric cyan and pink, sliding letters and drifting diagonals.",
        "values": {
            "fontSize": 47,
            "sizeVariation": 65,
            "verticalVariation": 50,
            "wordTilt": 70,
            "colorMode": 4,
            "textColor": "#63F4EF",
            "accentColor": "#F99CF8",
            "textEffect": 2,
            "introMode": 5,
            "introLinePercent": 45,
            "introEase": 1,
            "animationDistance": 30,
            "idleMode": 7,
            "motionIntensity": 55,
            "idleDistance": 9,
            "idlePeriod": 2000,
            "exitUnit": 1,
            "exitMode": 5,
            "exitDuration": 300,
            "positionMode": 12,
            "phraseMode": 2,
            "rowTilt": 10,
            "stairStep": 20,
            "sidewaysChance": 25,
            "lineWidth": 65
        }
    },
    {
        "name": "Paper Ghost",
        "description": "Warm white, quiet fades and a centred, airy composition.",
        "values": {
            "fontFamily": "serif",
            "fontSize": 42,
            "bold": false,
            "italic": false,
            "letterSpacing": 1,
            "sizeVariation": 15,
            "verticalVariation": 5,
            "wordTilt": 0,
            "colorMode": 0,
            "textColor": "#FFF5E3",
            "textOpacity": 90,
            "introMode": 1,
            "introUnit": 2,
            "richTiming": false,
            "introLinePercent": 25,
            "introStagger": 0,
            "idleMode": 1,
            "motionIntensity": 15,
            "idleDistance": 4,
            "idlePeriod": 4300,
            "exitMode": 0,
            "exitUnit": 2,
            "exitDuration": 520,
            "exitStagger": 0,
            "reverseExit": false,
            "positionMode": 0,
            "lineWidth": 80,
            "wordSpacing": 80
        }
    },
    {
        "name": "Pixel Riot",
        "description": "Candy-coloured lettering, pop animations and a tiny pixel cat :3",
        "values": {
            "fontFamily": "monospace",
            "fontSize": 38,
            "sizeVariation": 80,
            "verticalVariation": 60,
            "wordTilt": 45,
            "colorMode": 2,
            "textColor": "#FDE68A",
            "accentColor": "#F9A8D4",
            "palette": "#FDE68A, #F9A8D4, #86EFAC, #93C5FD, #C4B5FD",
            "textEffect": 1,
            "shadowColor": "#252035",
            "introMode": 4,
            "introLinePercent": 30,
            "introEase": 3,
            "idleMode": 3,
            "motionIntensity": 65,
            "idleIntensityBpmResponse": 100,
            "idleDistance": 7,
            "idlePeriod": 1400,
            "exitMode": 3,
            "exitDuration": 350,
            "exitBpmResponse": -75,
            "positionMode": 14,
            "phraseMode": 2,
            "rowTilt": 6,
            "stairStep": 15,
            "sidewaysChance": 35,
            "sidewaysMaxLetters": 3,
            "lineWidth": 68,
            "catEnabled": true,
            "catStyle": 0,
            "catSize": 104,
            "catX": 85,
            "catY": 85,
            "catWrapText": true,
            "catWrapPadding": 4,
            "catAutoBeat": true
        }
    },
    {
        "name": "Velvet Orbit",
        "description": "Rose and peach, slow swaying words and a high-res companion.",
        "values": {
            "fontFamily": "sans-serif",
            "fontSize": 45,
            "bold": false,
            "italic": true,
            "sizeVariation": 55,
            "verticalVariation": 35,
            "wordTilt": 25,
            "colorMode": 4,
            "textColor": "#FFE0C7",
            "accentColor": "#ECA5C4",
            "textOpacity": 95,
            "introMode": 2,
            "introLinePercent": 40,
            "idleMode": 7,
            "motionIntensity": 40,
            "idleDistance": 8,
            "idlePeriod": 3600,
            "exitMode": 2,
            "exitUnit": 1,
            "exitDuration": 650,
            "exitBpmResponse": -50,
            "positionMode": 10,
            "phraseMode": 1,
            "rowTilt": 4,
            "lineWidth": 70,
            "catEnabled": true,
            "catStyle": 1,
            "catSize": 116,
            "catX": 90,
            "catY": 85,
            "catWrapText": true,
            "catAutoBeat": true
        }
    }
]

var keys = Object.keys(defaults)

function styleFrom(values) {
    var result = {}
    for (var i=0; i<keys.length; i++) {
        var key=keys[i], fallback=defaults[key]
        var value=values && Object.prototype.hasOwnProperty.call(values,key) ? values[key] : fallback
        if(typeof value !== typeof fallback) value=fallback
        if(typeof fallback === "number") {
            if(!isFinite(value)) value=fallback
            var range=limits[key]
            value=Math.max(range[0],Math.min(range[1],Math.round(value)))
        }
        result[key]=value
    }
    return result
}
function factory(index) {
    var source=factories[index]
    return {name:source.name, description:source.description, values:styleFrom(source.values), custom:false}
}
function validIndex(index) { return Number.isInteger(index) && index>=0 && index<factories.length }
function decode(raw) {
    var data={}
    try { data=JSON.parse(raw || "{}") } catch(error) { return {} }
    if(!data || typeof data!=="object" || Array.isArray(data))return {}
    var result={}
    for(var i=0;i<factories.length;i++) {
        var slot=data[String(i)]
        if(slot && typeof slot==="object" && slot.values && typeof slot.values==="object" && !Array.isArray(slot.values)) {
            var name=typeof slot.name==="string" ? slot.name.trim().slice(0,40) : ""
            result[String(i)]={name:name || factories[i].name,values:styleFrom(slot.values)}
        }
    }
    return result
}
function slotFor(index, stored) {
    var original=factory(index)
    var entry=stored && stored[String(index)]
    if(!entry)return original
    return {name:entry.name,description:"Your saved style.",values:styleFrom(entry.values),custom:true}
}
function capture(page) {
    var result={}
    for(var i=0;i<keys.length;i++) {
        var key=keys[i]
        result[key]=page["cfg_"+key]
    }
    return styleFrom(result)
}
function load(page, values) {
    var style=styleFrom(values)
    for(var i=0;i<keys.length;i++) {
        var key=keys[i]
        page["cfg_"+key]=style[key]
    }
}
function save(raw, index, name, values) {
    if(!validIndex(index))return raw
    var slots=decode(raw)
    var label=typeof name==="string" ? name.trim().slice(0,40) : ""
    slots[String(index)]={name:label || slotFor(index,slots).name,values:styleFrom(values)}
    return JSON.stringify(slots)
}
function restore(raw,index) {
    var slots=decode(raw)
    if(validIndex(index))delete slots[String(index)]
    return JSON.stringify(slots)
}
function same(a,b) {
    for(var i=0;i<keys.length;i++)if(a[keys[i]]!==b[keys[i]])return false
    return true
}
function swatches(values) {
    if(values.colorMode===2 || values.colorMode===5) {
        var colors=String(values.palette).split(",").map(function(c){return c.trim()}).filter(function(c){return /^#[0-9a-f]{6}$/i.test(c)})
        if(colors.length)return colors.slice(0,5)
    }
    if(values.colorMode===3 || values.colorMode===6)return ["#FF9F9F","#FFE29A","#9BEBBD","#8FCAFA","#D5B0F8"]
    var first=/^#[0-9a-f]{6}$/i.test(values.textColor) ? values.textColor : "#FFFFFF"
    var second=/^#[0-9a-f]{6}$/i.test(values.accentColor) ? values.accentColor : "#A78BFA"
    return values.colorMode===0 ? [first] : [first,second]
}
