.pragma library

// A manually selected beat clock derived from the player's actual position.
// No audio capture, network request, or claim of automatic beat detection.
function frameFor(positionMs, bpm, offsetMs, playing) {
    if (!playing) return 0
    var tempo=Math.max(40,Math.min(240,Number(bpm)||120))
    var beats=(Math.max(0,Number(positionMs)||0)+(Number(offsetMs)||0))*tempo/60000
    var phase=beats-Math.floor(beats)
    if(phase<.16)return 2   // downbeat
    if(phase<.31)return 0   // rise back to neutral
    if(phase<.45)return 3   // rebound
    if(phase<.72)return 0
    if(phase<.90)return 1   // anticipation
    return 0
}

// Robust median of recent tap intervals; invalid pauses restart the sequence.
function tapsAfter(taps, timeMs) {
    var next=taps.slice(0)
    if(next.length){
        var interval=timeMs-next[next.length-1]
        if(interval<250)return next
        if(interval>1500)next=[]
    }
    next.push(timeMs)
    return next.slice(-6)
}
function tempoFor(taps) {
    if(taps.length<3)return 0
    var intervals=[]
    for(var i=1;i<taps.length;i++)intervals.push(taps[i]-taps[i-1])
    intervals.sort(function(a,b){return a-b})
    var middle=(intervals.length-1)/2
    var duration=(intervals[Math.floor(middle)]+intervals[Math.ceil(middle)])/2
    return Math.max(40,Math.min(240,Math.round(60000/duration)))
}

// Base settings apply at 120 BPM. Negative response shortens/reduces a
// value at faster tempos, positive response lengthens/increases it.
function adaptiveValue(base, bpm, response, minimum, maximum) {
    var v=Number(base),r=Number(response),tempo=Number(bpm)
    if(!isFinite(v))v=minimum
    if(!isFinite(r))r=0
    if(!isFinite(tempo)||tempo<=0)tempo=120
    tempo=Math.max(40,Math.min(240,tempo))
    r=Math.max(-200,Math.min(200,r))
    return Math.max(minimum,Math.min(maximum,v*Math.pow(tempo/120,r/100)))
}

// Percentage is measured against the actual cue interval (next cue or
// explicit line end). BPM response optionally scales that result.
function proportionalIntroDuration(lineMs, percent, bpm, response) {
    var length=Number(lineMs), p=Number(percent)
    if(!isFinite(length)||length<=0)length=2000
    if(!isFinite(p))p=0
    p=Math.max(0,Math.min(100,p))
    return adaptiveValue(length*p/100,bpm,response,Math.min(50,length),length)
}
function introProgressAt(elapsedMs, durationMs) {
    var elapsed=Number(elapsedMs),duration=Number(durationMs)
    if(!isFinite(elapsed))elapsed=0
    if(!isFinite(duration)||duration<=0)return 1
    return Math.max(0,Math.min(1,elapsed/duration))
}
