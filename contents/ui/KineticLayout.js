.pragma library

function hashString(value) {
    var hash = 2166136261
    value = String(value)
    for (var i = 0; i < value.length; i++) {
        hash ^= value.charCodeAt(i)
        hash = Math.imul(hash, 16777619)
    }
    return hash >>> 0
}
function clamp(value, minimum, maximum) { return Math.max(minimum, Math.min(maximum, value)) }
function easeOut(value) { var t=clamp(value,0,1); return 1-Math.pow(1-t,3) }
function easeIn(value) { var t=clamp(value,0,1); return t*t }
function wordProgress(progress,index,count) { return revealProgress(progress,index,count,46,false) }
function revealProgress(progress,index,count,stagger,reverse) {
    if (progress >= 1) return 1
    if (progress <= 0) return 0
    var spread = count <= 1 ? 0 : clamp(stagger/100,0,0.94)
    var rank = reverse ? count-1-index : index
    return clamp((progress - spread*rank/Math.max(1,count-1))/(1-spread),0,1)
}
function easing(t, mode) {
    t=clamp(t,0,1)
    if(mode===1) return easeOut(t)
    if(mode===2) return t*t*(3-2*t)
    if(mode===3) return t===0 || t===1 ? t : Math.pow(2,-7*t)*Math.sin((t*3-0.75)*2*Math.PI/3)+1
    return t
}
// Keep accents, surrogate pairs, emoji modifiers and ZWJ sequences together.
function glyphs(text) {
    var points = Array.from(text), out=[], join=false
    for(var i=0;i<points.length;i++){
        var c=points[i], cp=c.codePointAt(0)
        var combining=(cp>=0x300&&cp<=0x36f)||(cp>=0xfe00&&cp<=0xfe0f)||(cp>=0x1f3fb&&cp<=0x1f3ff)||(cp>=0x1ab0&&cp<=0x1aff)||(cp>=0x20d0&&cp<=0x20ff)
        if(out.length && (combining || join || cp===0x200d)) out[out.length-1]+=c
        else out.push(c)
        join=cp===0x200d
    }
    return out
}
function tokenize(text, strength, measure, fontHeight, opts) {
    opts=opts||{}
    var sizeStrength=opts.sizeVariation===undefined?strength:clamp(opts.sizeVariation/100,0,1)
    var stretch=opts.verticalVariation===undefined?strength:clamp(opts.verticalVariation/100,0,1)
    var tiltStrength=opts.wordTilt===undefined?strength:clamp(opts.wordTilt/100,0,1)
    var rows = String(text).split(/\r?\n/), words=[], total=0, cursor=0
    for(var i=0;i<rows.length;i++){
        var tokens=rows[i].match(/\S+/g)||[]
        if(!tokens.length)continue
        var longest=0
        for(var j=1;j<tokens.length;j++) if(tokens[j].length>tokens[longest].length) longest=j
        for(j=0;j<tokens.length;j++){
            var word=tokens[j], hash=hashString(word+":"+words.length+":"+text)
            var wordStart=String(text).indexOf(word,cursor)
            cursor=wordStart+word.length
            var jitter=(hash%1000)/1000, hero=tokens.length>1&&j===longest
            var target=hero?1.55:word.length<=3?0.65+jitter*0.17:0.87+jitter*0.34
            if(tokens.length===1)target=1.14
            var sx=1+(target-1)*sizeStrength
            var vertical=hero?1.17:0.92+((hash>>>12)%20)/100
            var sy=sx*(1+(vertical-1)*stretch)
            var lift=(hero?-0.09:(((hash>>>7)%200)/100-1)*0.20)*fontHeight*stretch
            var tilt=(((hash>>>4)%200)/100-1)*7*tiltStrength
            var advance=Number(measure(word))
            if(!isFinite(advance)||advance<=0) advance=fontHeight*Math.max(1,word.length)*0.5
            var letters=[], pieces=glyphs(word), prefix=""
            for(var k=0;k<pieces.length;k++){
                var ch=pieces[k], start=Number(measure(prefix+ch))-Number(measure(ch))
                if(!isFinite(start))start=0
                letters.push({text:ch,index:total++,start:wordStart+prefix.length,end:wordStart+prefix.length+ch.length,x:Math.max(0,start),phase:(hashString(ch+":"+total)%628)/100})
                prefix+=ch
            }
            words.push({text:word,breakBefore:j===0&&words.length>0,sx:sx,sy:sy,lift:lift,tilt:tilt,advance:advance,phase:(hash%628)/100,index:words.length,hero:hero,letters:letters})
        }
    }
    return {words:words,total:total}
}

function anchorFor(mode,index,key,customX,customY,travel) {
    var anchors=[[.5,.5],[0,0],[.5,0],[1,0],[0,.5],[1,.5],[0,1],[.5,1],[1,1]]
    index=Math.max(0,Math.floor(index||0))
    mode=Number(mode)||0
    var x=.5,y=.5,dynamic=false
    if(mode>=0 && mode<=8){ x=anchors[mode][0];y=anchors[mode][1] }
    else if(mode===9){x=index%2?0:1;y=index%2?1:0;dynamic=true}
    else if(mode===10){var a=[1,3,8,6][index%4];x=anchors[a][0];y=anchors[a][1];dynamic=true}
    else if(mode===11){var b=[3,6,1,8,5,4,2,7,0][index%9];x=anchors[b][0];y=anchors[b][1];dynamic=true}
    else if(mode===12){
        var h=hashString(String(key)+":"+index)
        // Alternate horizontal halves so consecutive cues visibly move when room permits.
        x=(index%2?0.05:0.55)+(h%400)/1000
        y=((h>>>10)%1000)/999
        dynamic=true
    } else if(mode===13){x=clamp((customX===undefined?50:customX)/100,0,1);y=clamp((customY===undefined?50:customY)/100,0,1)}
    if(dynamic){var t=clamp((travel===undefined?100:travel)/100,0,1);x=.5+(x-.5)*t;y=.5+(y-.5)*t}
    return {x:x,y:y}
}

function pack(words,factor,availableWidth,fontHeight,gap,strength,opts) {
    var rows=[],row=null
    var padX=Math.max(2,fontHeight*(0.055+strength*0.075))*factor
    var padY=Math.max(2,fontHeight*(0.08+strength*0.11))*factor
    for(var i=0;i<words.length;i++){
        var w=words[i],wx=w.advance*w.sx*factor+2*padX,wy=fontHeight*w.sy*factor+2*padY,lift=w.lift*factor
        if(!row||w.breakBefore||(row.words.length&&row.width+gap*factor+wx>availableWidth)){
            row={words:[],width:0,height:0};rows.push(row)
        }
        var x=row.width+(row.words.length?gap*factor:0)
        row.words.push({word:w,width:wx,height:wy,x:x,lift:lift})
        row.width=x+wx
        row.height=Math.max(row.height,wy+2*Math.abs(lift))
    }
    var rowGap=Math.max(0,fontHeight*(opts.lineGap===undefined?.025:opts.lineGap/100))*factor
    var totalHeight=0,maxWidth=0
    for(var r=0;r<rows.length;r++){ totalHeight+=rows[r].height+(r?rowGap:0);maxWidth=Math.max(maxWidth,rows[r].width) }
    return {rows:rows,height:totalHeight,width:maxWidth,rowGap:rowGap}
}


// LyricFlow creative typography: independent phrase rows, diagonal steps,
// and rotated words. Compute rotated bounding boxes before fitting the cue.
function rotatedBox(w,h,degrees) {
    var a=degrees*Math.PI/180, c=Math.abs(Math.cos(a)), s=Math.abs(Math.sin(a))
    return {width:c*w+s*h,height:s*w+c*h}
}
function creativePack(words,factor,availableWidth,fontHeight,gap,strength,opts) {
    var rows=[], row=null
    var padX=Math.max(2,fontHeight*(0.055+strength*0.075))*factor
    var padY=Math.max(2,fontHeight*(0.08+strength*0.11))*factor
    var mode=Number(opts.phraseMode)||0
    var key=String(opts.cueKey||"")+":"+words.map(function(w){return w.text}).join(" ")
    var chance=clamp(Number(opts.sidewaysChance)||0,0,100)
    var cutoff=clamp(Number(opts.sidewaysMaxLetters)||3,2,5)
    function newRow(){
        var n=rows.length, h=hashString(key+":row:"+n)
        var limit=mode===1?2+h%3:mode===2?(n%2?3+h%3:1+h%2):mode===3?1:Infinity
        row={words:[],baseWidth:0,limit:limit,seed:h}
        rows.push(row)
    }
    var previousSideways=false
    for(var i=0;i<words.length;i++){
        var w=words[i], next=words[i+1], h=hashString(key+":word:"+i)
        var tilt=w.tilt, sideScale=1
        var sideways=!previousSideways&&!!next&&w.letters.length>=2&&w.letters.length<=cutoff&&h%100<chance
        previousSideways=sideways
        if(sideways){
            tilt=(h>>>10)%2?90:-90
            // The rotated word fits in the following letter's font box.
            var firstWidth=next.letters.length>1?next.letters[1].x:next.advance
            if(!(firstWidth>0))firstWidth=next.advance/Math.max(1,next.letters.length)
            sideScale=Math.min(1,(fontHeight*next.sy)/(w.advance*w.sx),
                (firstWidth*next.sx)/(fontHeight*w.sy))
        }
        var wx=(w.advance*w.sx*factor+2*padX)*sideScale
        var wy=(fontHeight*w.sy*factor+2*padY)*sideScale
        var box=rotatedBox(wx,wy,tilt)
        if(!row||w.breakBefore||(row.words.length&&(row.words.length>=row.limit||
                row.baseWidth+gap*factor+box.width>availableWidth)))newRow()
        var left=row.baseWidth+(row.words.length?gap*factor:0)
        row.words.push({word:w,width:wx,height:wy,cx:left+box.width/2,cy:w.lift*factor,tilt:tilt,sideScale:sideScale})
        row.baseWidth=left+box.width
    }
    var totalHeight=0,maxWidth=0
    var rowGap=Math.max(0,fontHeight*(opts.lineGap===undefined?.025:opts.lineGap/100))*factor
    for(var r=0;r<rows.length;r++){
        var row=rows[r],seed=row.seed
        var maxTilt=clamp(Number(opts.rowTilt)||0,0,20)
        // Some rows stay horizontal; other rows tilt consistently as a group.
        var angle=seed%4===0?0:((seed>>>4)%2?1:-1)*maxTilt*(.5+(seed%51)/100)
        var rad=angle*Math.PI/180,c=Math.cos(rad),s=Math.sin(rad)
        var step=clamp(Number(opts.stairStep)||0,0,60)/100*fontHeight*factor
        if((seed>>>9)%2)step=-step
        var minX=Infinity,minY=Infinity,maxX=-Infinity,maxY=-Infinity
        for(var j=0;j<row.words.length;j++){
            var e=row.words[j]
            var x=e.cx-row.baseWidth/2
            var y=e.cy+(j-(row.words.length-1)/2)*step
            e.cx=c*x-s*y;e.cy=s*x+c*y;e.tilt+=angle
            var bound=rotatedBox(e.width,e.height,e.tilt)
            minX=Math.min(minX,e.cx-bound.width/2)
            maxX=Math.max(maxX,e.cx+bound.width/2)
            minY=Math.min(minY,e.cy-bound.height/2)
            maxY=Math.max(maxY,e.cy+bound.height/2)
        }
        row.width=maxX-minX;row.height=maxY-minY
        for(var j=0;j<row.words.length;j++){
            var e=row.words[j]
            // QML rotates each item's own rectangle around its centre.
            e.x=e.cx-minX-e.width/2
            e.y=e.cy-minY-e.height/2
        }
        totalHeight+=row.height+(r?rowGap:0)
        maxWidth=Math.max(maxWidth,row.width)
    }
    return {rows:rows,height:totalHeight,width:maxWidth,rowGap:rowGap,creative:true}
}

function buildBase(text,measure,fontHeight,spaceWidth,width,height,strength,centered,opts) {
    opts=opts||{}
    if(!text||width<1||height<1||fontHeight<=0)return {words:[],fallback:false,total:0}
    strength=clamp(Number(strength)||0,0,1)
    var maxMargin=Math.max(0,(Math.min(width,height)-1)/2)
    var margin=clamp(opts.edgePadding===undefined?Math.min(12,Math.max(4,Math.min(width,height)*.065)):opts.edgePadding,0,maxMargin)
    var roomWidth=Math.max(1,width-2*margin),roomHeight=Math.max(1,height-2*margin)
    var aw=roomWidth*clamp((opts.lineWidth===undefined?100:opts.lineWidth)/100,.15,1)
    var ah=roomHeight
    var anchor=anchorFor(opts.positionMode===undefined&&!centered?4:opts.positionMode,opts.cueIndex,opts.cueKey,opts.customX,opts.customY,opts.travel)
    var align=opts.lineAlign===undefined?(centered?0:1):opts.lineAlign
    var rect={x:margin+(roomWidth-aw)*anchor.x,y:margin,width:aw,height:ah,anchorY:anchor.y}
    // Plain-text fallback preserves shaping in RTL or complex script lines.
    if(/[\u0590-\u08ff]/.test(String(text))||opts.plain) return {words:[],fallback:true,total:0,rect:rect}
    var parsed=tokenize(text,strength,measure,fontHeight,opts),words=parsed.words
    if(!words.length)return {words:[],fallback:false,total:0}
    if(words.length>75||parsed.total>280)return {words:[],fallback:true,total:parsed.total,rect:rect}
    var gap=Math.max(1,spaceWidth*(opts.wordSpacing===undefined?.52:opts.wordSpacing/100))
    var creative=Number(opts.phraseMode)>0||Number(opts.rowTilt)>0||Number(opts.stairStep)>0||Number(opts.sidewaysChance)>0
    var packer=creative?creativePack:pack
    var factor=1,packed=packer(words,factor,aw,fontHeight,gap,strength,opts)
    for(var i=0;i<32&&(packed.height>ah||packed.width>aw);i++){
        var fit=Math.min(1,aw/Math.max(1,packed.width),ah/Math.max(1,packed.height))
        factor*=Math.min(.94,Math.max(.65,fit))
        packed=packer(words,factor,aw,fontHeight,gap,strength,opts)
    }
    if(packed.height>ah+.01||packed.width>aw+.01||factor<.20)return {words:[],fallback:true,total:parsed.total,rect:rect}
    var output=[], top=margin+Math.max(0,roomHeight-packed.height)*anchor.y
    var leftEdge=margin+Math.max(0,roomWidth-packed.width)*anchor.x
    for(var r=0;r<packed.rows.length;r++){
        var row=packed.rows[r],left=leftEdge+(packed.width-row.width)*(align===1?0:align===2?1:.5)
        for(var j=0;j<row.words.length;j++){
            var e=row.words[j],w=e.word
            output.push({text:w.text,index:w.index,x:left+e.x,y:top+(packed.creative?e.y:(row.height-e.height)/2+e.lift),width:e.width,height:e.height,
                sx:w.sx*factor*(e.sideScale||1),sy:w.sy*factor*(e.sideScale||1),tilt:packed.creative?e.tilt:w.tilt,phase:w.phase,fit:factor,advance:w.advance,hero:w.hero,letters:w.letters})
        }
        top+=row.height+packed.rowGap
    }
    return {words:output,total:parsed.total,fallback:false,rect:rect}
}

function validHex(value,fallback){
    return /^#[0-9a-fA-F]{6}$/.test(String(value))?String(value):fallback
}
function palette(source){
    var values=String(source||"").split(/[\s,;]+/),out=[]
    for(var i=0;i<values.length;i++) if(/^#[0-9a-fA-F]{6}$/.test(values[i]))out.push(values[i])
    return out.length?out:["#A78BFA","#F7A8DB","#FACD86","#9CD9FF","#99D6B2"]
}
function rgbHex(r,g,b){
    function part(x){var s=Math.round(clamp(x,0,255)).toString(16);return s.length<2?"0"+s:s}
    return "#"+part(r)+part(g)+part(b)
}
function mix(a,b,t){
    a=validHex(a,"#FFFFFF");b=validHex(b,"#A78BFA");t=clamp(t,0,1)
    var x=parseInt(a.slice(1),16),y=parseInt(b.slice(1),16)
    return rgbHex(((x>>16)&255)*(1-t)+((y>>16)&255)*t,((x>>8)&255)*(1-t)+((y>>8)&255)*t,(x&255)*(1-t)+(y&255)*t)
}
function rainbow(h){
    h=((h%1)+1)%1
    var n=h*6,i=Math.floor(n),f=n-i,v=255,p=125,q=v-(v-p)*f,t=p+(v-p)*f
    return rgbHex.apply(null,[[v,t,p],[q,v,p],[p,v,t],[p,q,v],[t,p,v],[v,p,q]][i%6])
}
function textColor(opts,key,wordIndex,letterIndex,total,hero){
    var primary=validHex(opts.textColor,"#FFFFFF"),accent=validHex(opts.accentColor,"#A78BFA")
    var colors=palette(opts.palette),seed=hashString(key)
    switch(Number(opts.colorMode)||0){
    case 1:return hero?accent:primary
    case 2:return colors[(seed+wordIndex)%colors.length]
    case 3:return rainbow((seed%360)/360+wordIndex*.17)
    case 4:return mix(primary,accent,letterIndex/Math.max(1,total-1))
    case 5:return colors[seed%colors.length]
    case 6:return rainbow((seed%360)/360+letterIndex*.065)
    case 7:return wordIndex%2?accent:primary
    default:return primary
    }
}


// Actual timed spans, with interpolated character starts inside each span.
// Return -1 when there is no timing for the target character.
function timedProgress(segments, start, end, playhead, fadeMs) {
    for(var i=0;i<segments.length;i++){
        var span=segments[i]
        if(start>=span.end || end<=span.start) continue
        var fraction=clamp((start-span.start)/Math.max(1,span.end-span.start),0,1)
        var spanDuration=Math.max(0,span.end_ms-span.ms)
        var at=span.ms+spanDuration*fraction
        var fade=Math.max(1,Math.min(fadeMs,spanDuration/Math.max(1,span.end-span.start)||fadeMs))
        return clamp((playhead-at)/fade,0,1)
    }
    // Untimed punctuation follows the nearest timed character rather than
    // appearing ahead of the sung text.
    for(var j=segments.length-1;j>=0;j--){
        var previous=segments[j]
        if(previous.end<=start)return clamp((playhead-previous.end_ms)/Math.max(1,fadeMs),0,1)
    }
    return segments.length ? clamp((playhead-segments[0].ms)/Math.max(1,fadeMs),0,1) : -1
}

// Flow into disjoint regions surrounding the cat's protected rectangle.
function build(text,measure,fontHeight,spaceWidth,width,height,strength,centered,opts) {
    opts=opts||{}
    var normal=buildBase(text,measure,fontHeight,spaceWidth,width,height,strength,centered,opts)
    var a=opts.avoidRect
    var stick=Number(opts.positionMode)===14
    var wrap=!!a && a.wrap!==false
    if(!a||!text||a.width<=0||a.height<=0||(!stick&&!wrap))return normal
    function wordBounds(w){
        var b=rotatedBox(w.width,w.height,w.tilt)
        return {x:w.x+(w.width-b.width)/2,y:w.y+(w.height-b.height)/2,width:b.width,height:b.height}
    }
    function intersects(b){
        return b.x<a.x+a.width && b.x+b.width>a.x && b.y<a.y+a.height && b.y+b.height>a.y
    }
    // A native Text fallback has an available rectangle larger than the
    // rendered glyphs. Estimate its aligned text block rather than treating
    // the entire widget-sized rectangle as occupied.
    function fallbackBounds(rect){
        if(!rect)return null
        var maxW=0,lines=0,breaks=String(text).split(/\r?\n/)
        for(var i=0;i<breaks.length;i++){
            var words=breaks[i].match(/\S+/g)||[],line=""
            for(var j=0;j<words.length;j++){
                var joined=line?line+" "+words[j]:words[j]
                if(line && Number(measure(joined))>rect.width){
                    maxW=Math.max(maxW,Number(measure(line))||0);lines++;line=words[j]
                }else line=joined
            }
            var lineW=Number(measure(line))||0
            lines+=Math.max(1,Math.ceil(lineW/Math.max(1,rect.width)))
            maxW=Math.max(maxW,lineW)
        }
        var w=Math.min(rect.width,maxW+fontHeight*.1)
        var h=Math.min(rect.height,Math.max(1,lines)*fontHeight*1.1)
        var align=opts.lineAlign===undefined?(centered?0:1):opts.lineAlign
        return {x:rect.x+(rect.width-w)*(align===1?0:align===2?1:.5),
                y:rect.y+(rect.height-h)*(rect.anchorY<.3?0:rect.anchorY>.7?1:.5),
                width:w,height:h}
    }
    var originalBoxes=normal.fallback?[fallbackBounds(normal.rect)]:normal.words.map(wordBounds)
    originalBoxes=originalBoxes.filter(function(b){return !!b})
    if(!originalBoxes.length)return normal
    // Ordinary positioning must remain byte-for-byte identical unless the
    // actual lyric layout hits the protected cat rectangle.
    if(!stick&&!originalBoxes.some(intersects))return normal
    var originalLeft=Infinity,originalTop=Infinity,originalRight=-Infinity,originalBottom=-Infinity
    originalBoxes.forEach(function(b){
        originalLeft=Math.min(originalLeft,b.x);originalTop=Math.min(originalTop,b.y)
        originalRight=Math.max(originalRight,b.x+b.width);originalBottom=Math.max(originalBottom,b.y+b.height)
    })
    var originalX=(originalLeft+originalRight)/2,originalY=(originalTop+originalBottom)/2
    function catDistance(x,y,w,h){
        var dx=Math.max(0,a.x-x-w,x-a.x-a.width)
        var dy=Math.max(0,a.y-y-h,y-a.y-a.height)
        return Math.sqrt(dx*dx+dy*dy)
    }
    var catX=a.x+a.width/2,catY=a.y+a.height/2
    var m=clamp(opts.edgePadding===undefined?Math.min(12,Math.max(4,Math.min(width,height)*.065)):opts.edgePadding,0,Math.max(0,(Math.min(width,height)-1)/2))
    var l=m,t=m,r=width-m,b=height-m
    var al=clamp(a.x,l,r),ar=clamp(a.x+a.width,l,r),at=clamp(a.y,t,b),ab=clamp(a.y+a.height,t,b)
    var zones=[
        {x:l,y:t,width:r-l,height:at-t},
        {x:l,y:at,width:al-l,height:ab-at},
        {x:ar,y:at,width:r-ar,height:ab-at},
        {x:l,y:ab,width:r-l,height:b-ab}
    ]
    var anchor=anchorFor(opts.positionMode===undefined&&!centered?4:opts.positionMode,opts.cueIndex,opts.cueKey,opts.customX,opts.customY,opts.travel)
    var parsed=tokenize(text,strength,measure,fontHeight,opts)
    var gap=Math.max(1,spaceWidth*(opts.wordSpacing===undefined?.52:opts.wordSpacing/100))
    // With wrapping off, Stick to cat uses just one adjacent region.
    // With wrapping on, a long cue may flow through multiple regions.
    var orders=wrap?[[0,1,2,3],[0,2,1,3],[0,1,3],[0,2,3],[1],[2],[0],[3]]:[[1],[2],[0],[3]]
    var align=opts.lineAlign===undefined?(centered?0:1):opts.lineAlign
    if(!normal.fallback && parsed.words.length<=75){
        var fallbackCandidate=null,fallbackScore=Infinity,firstFit=0
        for(var factor=1;factor>=.20;factor*=.86){
            var best=null,bestScore=Infinity,bestNearest=Infinity
            for(var k=0;k<orders.length;k++){
                var output=[],used=0,cx=0,cy=0,count=0,distance=0,furthest=0,nearest=Infinity,displacement=0
                for(var zi=0;zi<orders[k].length&&used<parsed.words.length;zi++){
                    var region=orders[k][zi],z=zones[region],top=0,rows=[]
                    if(z.width<1||z.height<1)continue
                    var allowed=z.width*clamp((opts.lineWidth===undefined?100:opts.lineWidth)/100,.15,1)
                    while(used<parsed.words.length){
                        var remaining=parsed.words.slice(used)
                        var packed=creativePack(remaining,factor,allowed,fontHeight,gap,strength,opts)
                        var row=packed.rows[0]
                        // Rotation can make the first row wider than its unrotated width.
                        while(row.words.length>1&&(row.width>allowed+.01||top+row.height>z.height+.01)){
                            remaining=remaining.slice(0,row.words.length-1)
                            packed=creativePack(remaining,factor,allowed,fontHeight,gap,strength,opts)
                            row=packed.rows[0]
                        }
                        if(row.width>allowed+.01||top+row.height>z.height+.01)break
                        rows.push({row:row,top:top})
                        used+=row.words.length
                        top+=row.height+packed.rowGap
                    }
                    if(!rows.length)continue
                    var usedHeight=rows[rows.length-1].top+rows[rows.length-1].row.height
                    // Stick mode hugs the cat. Ordinary wrapping instead
                    // keeps the group as close as possible to its old position.
                    var v=stick?(region===0?z.y+z.height-usedHeight:region===3?z.y:
                        clamp(catY-usedHeight/2,z.y,z.y+z.height-usedHeight)):
                        clamp(originalY-usedHeight/2,z.y,z.y+z.height-usedHeight)
                    var groupW=0
                    for(var ri=0;ri<rows.length;ri++)groupW=Math.max(groupW,rows[ri].row.width)
                    var groupX=clamp(originalX-groupW/2,z.x,z.x+z.width-groupW)
                    for(var ri=0;ri<rows.length;ri++){
                        var row=rows[ri].row
                        var x=stick?(region===1?z.x+z.width-row.width:region===2?z.x:
                            clamp(catX-row.width/2,z.x,z.x+z.width-row.width)):
                            groupX+(groupW-row.width)*(align===1?0:align===2?1:.5)
                        for(var j=0;j<row.words.length;j++){
                            var e=row.words[j],w=e.word
                            var item={text:w.text,index:w.index,x:x+e.x,y:v+rows[ri].top+e.y,width:e.width,height:e.height,
                                sx:w.sx*factor*(e.sideScale||1),sy:w.sy*factor*(e.sideScale||1),tilt:e.tilt,phase:w.phase,fit:factor,advance:w.advance,hero:w.hero,letters:w.letters}
                            output.push(item)
                            cx+=item.x+item.width/2;cy+=item.y+item.height/2;count++
                            var bounds=rotatedBox(item.width,item.height,item.tilt)
                            var d=catDistance(item.x+(item.width-bounds.width)/2,
                                item.y+(item.height-bounds.height)/2,bounds.width,bounds.height)
                            distance+=d;furthest=Math.max(furthest,d);nearest=Math.min(nearest,d)
                            var previous=normal.fallback?null:originalBoxes[w.index]
                            var px=previous?previous.x+previous.width/2:originalX
                            var py=previous?previous.y+previous.height/2:originalY
                            displacement+=Math.hypot((item.x+item.width/2-px)/Math.max(1,width),
                                                     (item.y+item.height/2-py)/Math.max(1,height))
                        }
                    }
                }
                if(used===parsed.words.length&&count){
                    var proximity=(distance/count+furthest*.18)/Math.max(1,fontHeight,a.width,a.height)
                    var score=stick?proximity+.12*(Math.pow(cx/count/width-anchor.x,2)+Math.pow(cy/count/height-anchor.y,2))
                        +3*Math.max(0,nearest-5)/Math.max(1,fontHeight):
                        displacement/count+.14*Math.hypot((cx/count-originalX)/Math.max(1,width),
                                                          (cy/count-originalY)/Math.max(1,height))
                    if(score<bestScore){bestScore=score;best=output;bestNearest=nearest}
                }
            }
            if(best){
                var candidate={words:best,total:parsed.total,fallback:false,rect:normal.rect}
                if(!stick||bestNearest<=5)return candidate
                // A slightly smaller line can fit right beside the cat when
                // a diagonal row at full size only fits at a distance.
                if(!firstFit)firstFit=factor
                var cost=bestScore+1.5*(1-factor)
                if(cost<fallbackScore){fallbackScore=cost;fallbackCandidate=candidate}
            }
            if(firstFit&&factor<firstFit*.72)break
        }
        if(fallbackCandidate)return fallbackCandidate
    }
    // Complex scripts and very long cues retain shaping in a safe region.
    var region=0,regionScore=Infinity
    for(var i=0;i<zones.length;i++){
        var zone=zones[i]
        if(zone.width<1||zone.height<1)continue
        var loss=1-Math.min(1,zone.width/Math.max(1,originalRight-originalLeft),zone.height/Math.max(1,originalBottom-originalTop))
        var dx=Math.max(0,zone.x-originalX,originalX-zone.x-zone.width)/Math.max(1,width)
        var dy=Math.max(0,zone.y-originalY,originalY-zone.y-zone.height)/Math.max(1,height)
        var score=stick?-(zone.width*zone.height):loss+Math.hypot(dx,dy)
        if(score<regionScore){region=i;regionScore=score}
    }
    var z=zones[region]
    // If the cat consumes the entire usable widget, keep lyrics visible
    // rather than dropping the cue. Reducing the cat or edge padding helps.
    if(z.width<12||z.height<12)return normal
    var local={}
    for(var key in opts)local[key]=opts[key]
    local.edgePadding=0;local.lineWidth=100;local.avoidRect=null
    local.plain=true
    // Preserve shaping, but align fallback text toward the adjacent cat edge.
    var w=z.width
    if(region===0||region===3){
        var measured=String(text).split(/\r?\n/).reduce(function(max,line){return Math.max(max,Number(measure(line))||0)},0)
        w=Math.min(z.width,Math.max(a.width,measured+fontHeight*.15))
    }
    var x=stick?(region===1?z.x+z.width-w:region===2?z.x:clamp(catX-w/2,z.x,z.x+z.width-w)):
        clamp(originalX-w/2,z.x,z.x+z.width-w)
    var result=buildBase(text,measure,fontHeight,spaceWidth,w,z.height,strength,centered,local)
    if(result.rect){
        result.rect.x+=x;result.rect.y+=z.y
        result.rect.anchorY=stick?(region===0?1:region===3?0:.5):clamp((originalY-z.y)/Math.max(1,z.height),0,1)
        result.rect.wrapAlign=stick?(region===1?2:region===2?1:0):align
    }
    return result
}
