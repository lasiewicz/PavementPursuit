'*************************************************************
'** Pavement Pursuit - v1
'** A Pole Position-style pseudo-3D racer: a perspective road
'** built from stacked horizontal bands, procedurally generated
'** curves, oncoming traffic, a qualifying-time/distance stage
'** system, lives, and a persistent high score.
'*************************************************************

function init()
    m.screenWidth = 1280
    m.screenHeight = 720

    m.splashGroup = m.top.findNode("splashGroup")
    m.menuGroup = m.top.findNode("menuGroup")
    m.worldGroup = m.top.findNode("worldGroup")
    m.gameOverGroup = m.top.findNode("gameOverGroup")

    m.roadGroup = m.top.findNode("roadGroup")
    m.carsGroup = m.top.findNode("carsGroup")
    m.playerCarGroup = m.top.findNode("playerCarGroup")
    m.explosionPoster = m.top.findNode("explosionPoster")
    m.explosionBaseSize = 150.0

    m.scoreLabel = m.top.findNode("scoreLabel")
    m.highScoreLabel = m.top.findNode("highScoreLabel")
    m.livesLabel = m.top.findNode("livesLabel")
    m.timeLabel = m.top.findNode("timeLabel")
    m.stageLabel = m.top.findNode("stageLabel")
    m.speedLabel = m.top.findNode("speedLabel")
    m.messageLabel = m.top.findNode("messageLabel")
    m.offRoadLabel = m.top.findNode("offRoadLabel")

    m.menuOptionNewGame = m.top.findNode("menuOptionNewGame")
    m.menuOptionExit = m.top.findNode("menuOptionExit")
    m.menuHighScore = m.top.findNode("menuHighScore")

    m.gameOverTitle = m.top.findNode("gameOverTitle")
    m.gameOverScore = m.top.findNode("gameOverScore")

    m.tickTimer = m.top.findNode("tickTimer")
    m.crashTimer = m.top.findNode("crashTimer")
    m.bannerTimer = m.top.findNode("bannerTimer")
    m.phaseTimer = m.top.findNode("phaseTimer")
    m.sfxAudio = m.top.findNode("sfxAudio")

    ' ---- font sizing ----
    for each id in ["scoreLabel", "highScoreLabel", "livesLabel", "timeLabel", "stageLabel", "menuHighScore"]
        node = m.top.findNode(id)
        if node <> invalid then node.font.size = 28
    end for
    m.speedLabel.font.size = 24
    m.messageLabel.font.size = 40
    m.offRoadLabel.font.size = 30
    m.top.findNode("splashTitle").font.size = 56
    m.top.findNode("splashByline").font.size = 26
    m.top.findNode("splashPrompt").font.size = 24
    m.top.findNode("menuTitle").font.size = 48
    m.menuOptionNewGame.font.size = 32
    m.menuOptionExit.font.size = 32
    m.gameOverTitle.font.size = 44
    m.gameOverScore.font.size = 28

    ' ---- road/perspective tuning ----
    m.horizonY = 170.0
    m.bottomY = 700.0
    m.numBands = 32
    m.viewDistance = 2400.0
    m.bandWorldLength = m.viewDistance / m.numBands
    m.maxRoadWidth = 860.0
    m.curveStepLength = 40.0
    m.curveStrength = 0.9
    m.stripeLen = 200.0
    m.roadColorA = "0x4A4A52FF"
    m.roadColorB = "0x53535BFF"
    m.rumbleColorA = "0xE23D3DFF"
    m.rumbleColorB = "0xF2E8D5FF"

    ' ---- player tuning ----
    m.playerCarWidth = 110.0
    m.playerCarHeight = 62.0
    m.playerScreenY = 636.0
    m.playerMinX = 40.0
    m.playerMaxX = m.screenWidth - 40.0 - m.playerCarWidth
    m.steerSpeed = 620.0
    ' *Base values are the race-1/qualifying baseline; EnterRace() scales
    ' the live m.maxSpeed/m.accel/m.baseOpponentSpeed up from these anchors
    ' per race number, and StartRace() resets back to them for a new game.
    m.maxSpeedBase = 560.0
    m.accelBase = 170.0
    m.maxSpeed = m.maxSpeedBase
    m.accel = m.accelBase
    m.brakeDecel = 500.0
    m.offRoadDrag = 480.0

    ' ---- opponent tuning ----
    m.opponentCarWidth = 76.0
    m.opponentCarHeight = 42.0
    m.opponentCarImages = ["pkg:/images/car_gold.png", "pkg:/images/car_green.png", "pkg:/images/car_pink.png", "pkg:/images/car_blue.png"]
    m.opponentSpeedBase = 260.0
    m.baseOpponentSpeed = m.opponentSpeedBase
    m.opponentSpeedVariance = 80.0
    m.opponentSpawnIntervalBase = 2.2
    m.maxOpponents = 5
    m.carCollisionDistance = 30.0
    m.carPassDistance = -20.0

    ' race 1, 2, 3, 4 speed multiplier - "starting with race 2 it should
    ' get faster, race 3 even faster, race 4 very fast"
    m.raceSpeedMultipliers = [1.0, 1.3, 1.65, 2.05]

    ' ---- qualifying / race-series tuning ----
    ' 4x the original distances/times - races were running too short
    m.totalRaces = 4
    m.baseQualifyTime = 180.0
    m.qualifyDistance = 14000.0
    m.raceTimeLimit = 300.0
    m.raceDistanceGoal = 24000.0

    m.opponents = []
    m.trackStepCurves = []
    m.curveOffsets = []

    m.highScore = LoadHighScore()

    InitRoadBands()

    m.tickTimer.observeField("fire", "onTick")
    m.crashTimer.observeField("fire", "onCrashTimer")
    m.bannerTimer.observeField("fire", "onBannerTimer")
    m.phaseTimer.observeField("fire", "onPhaseTimer")

    ' ---- sound content: everything through one shared Audio node (mp3s
    ' need it since SoundEffect is wav-only, and it's simplest to keep the
    ' short wav stingers on the same node/helpers rather than mixing in
    ' SoundEffect nodes too) ----
    m.startContent = CreateObject("roSGNode", "ContentNode")
    m.startContent.url = "pkg:/sounds/start.mp3"
    m.engineContent = CreateObject("roSGNode", "ContentNode")
    m.engineContent.url = "pkg:/sounds/engine.mp3"
    m.crashContent = CreateObject("roSGNode", "ContentNode")
    m.crashContent.url = "pkg:/sounds/crash.mp3"
    m.qualifyTone1Content = CreateObject("roSGNode", "ContentNode")
    m.qualifyTone1Content.url = "pkg:/sounds/qualify_tone1.wav"
    m.qualifyTone2Content = CreateObject("roSGNode", "ContentNode")
    m.qualifyTone2Content.url = "pkg:/sounds/qualify_tone2.wav"
    m.offRoadContent = CreateObject("roSGNode", "ContentNode")
    m.offRoadContent.url = "pkg:/sounds/off_road.wav"

    m.state = "splash"
    PlayOneShot(m.startContent)

    m.top.setFocus(true)
end function

'*************************************************************
'** Input
'*************************************************************

function onKeyEvent(key as string, press as boolean) as boolean
    handled = false

    if m.state = "splash"
        if key = "OK" and press
            GoToMenu()
            handled = true
        end if

    else if m.state = "menu"
        if press
            if key = "up" or key = "down"
                m.menuIndex = (m.menuIndex + 1) mod 2
                UpdateMenuHighlight()
                handled = true
            else if key = "OK"
                if m.menuIndex = 0
                    StartRace()
                else
                    m.top.quitRequested = true
                end if
                handled = true
            end if
        end if

    else if m.state = "racing"
        ' Gas is always on - a real Roku remote's d-pad can't reliably
        ' register a direction held at the same time as "up", so there's
        ' no accelerate button. OK is brake, left/right steer.
        if key = "left"
            m.steerLeftHeld = press
            handled = true
        else if key = "right"
            m.steerRightHeld = press
            handled = true
        else if key = "OK"
            m.brakeHeld = press
            handled = true
        end if

    else if m.state = "gameover"
        if key = "OK" and press
            GoToMenu()
            handled = true
        end if
    end if

    return handled
end function

'*************************************************************
'** Sound helpers - single shared Audio node (Roku only plays
'** one Audio node at a time), so engine loop and one-shots
'** always replace whatever's currently playing.
'*************************************************************

sub PlayOneShot(content as object)
    m.sfxAudio.loop = false
    m.sfxAudio.content = content
    m.sfxAudio.control = "play"
end sub

sub PlayLoop(content as object)
    m.sfxAudio.loop = true
    m.sfxAudio.content = content
    m.sfxAudio.control = "play"
end sub

sub StopAudio()
    m.sfxAudio.control = "stop"
end sub

sub PlayTwoTones(first as object, second as object)
    m.sfxAudio.loop = false
    m.sfxAudio.content = first
    m.sfxAudio.nextContentNode = second
    m.sfxAudio.control = "play"
end sub

'*************************************************************
'** High score (registry, on-device only)
'*************************************************************

function LoadHighScore() as integer
    reg = CreateObject("roRegistrySection", "PavementPursuitScores")
    raw = reg.Read("HighScore")
    if raw = ""
        return 0
    end if
    return raw.ToInt()
end function

sub SaveHighScore()
    reg = CreateObject("roRegistrySection", "PavementPursuitScores")
    reg.Write("HighScore", m.highScore.ToStr())
    reg.Flush()
end sub

'*************************************************************
'** Screen flow: splash -> menu -> racing -> gameover -> menu
'*************************************************************

sub GoToMenu()
    m.state = "menu"
    m.tickTimer.control = "stop"
    StopAudio()

    m.splashGroup.visible = false
    m.worldGroup.visible = false
    m.gameOverGroup.visible = false
    m.menuGroup.visible = true

    m.menuHighScore.text = "HIGH SCORE: " + m.highScore.ToStr()
    m.menuIndex = 0
    UpdateMenuHighlight()
end sub

sub UpdateMenuHighlight()
    if m.menuIndex = 0
        m.menuOptionNewGame.text = "> NEW GAME"
        m.menuOptionNewGame.color = "0xFFD966FF"
        m.menuOptionExit.text = "EXIT"
        m.menuOptionExit.color = "0x9C93B8FF"
    else
        m.menuOptionNewGame.text = "NEW GAME"
        m.menuOptionNewGame.color = "0x9C93B8FF"
        m.menuOptionExit.text = "> EXIT"
        m.menuOptionExit.color = "0xFFD966FF"
    end if
end sub

sub StartRace()
    m.state = "racing"

    m.distance = 0.0
    m.raceNumber = 1
    m.phaseTime = m.baseQualifyTime
    m.maxSpeed = m.maxSpeedBase
    m.accel = m.accelBase
    m.baseOpponentSpeed = m.opponentSpeedBase
    m.scoreFloat = 0.0
    m.score = 0
    m.lives = 3
    m.crashPaused = false

    m.playerSpeed = 0.0
    m.playerScreenX = (m.screenWidth / 2) - (m.playerCarWidth / 2)
    m.playerCarGroup.translation = [m.playerScreenX, m.playerScreenY]
    m.playerCarGroup.visible = true
    m.steerLeftHeld = false
    m.steerRightHeld = false
    m.brakeHeld = false
    m.onRoad = true
    m.wasOnRoad = true

    ' fresh procedurally generated track every run
    m.trackStepCurves = []
    m.curveGenCurrentValue = 0.0
    m.curveGenTargetValue = 0.0
    ' hold straight for the opening stretch (~1100 world units) before the
    ' procedural generator starts throwing curves - "races need to start
    ' with straight track and then get turns"
    m.curveGenStepsRemaining = 28
    m.curveOffsets = []

    for each opp in m.opponents
        m.carsGroup.removeChild(opp.node)
    end for
    m.opponents = []

    HideBanner()
    m.offRoadLabel.visible = false

    m.menuGroup.visible = false
    m.gameOverGroup.visible = false
    m.worldGroup.visible = true

    RecomputeCurveOffsets()
    UpdateRoadVisuals()
    UpdateHud()

    EnterQualifyIntro()
end sub

'*************************************************************
'** Qualify -> race -> result flow. m.state stays "racing" (so
'** input/crash handling keep working) while m.phase tracks
'** which part of that sequence is active. The world is frozen
'** (tickTimer stopped) during the intro/result beats and only
'** ticks during "qualifying" and "race".
'*************************************************************

sub EnterQualifyIntro()
    m.phase = "qualify_intro"
    m.tickTimer.control = "stop"
    m.stageLabel.text = "QUALIFYING"

    ShowBanner("PREPARE TO QUALIFY")
    PlayTwoTones(m.qualifyTone1Content, m.qualifyTone2Content)

    m.phaseTimer.duration = 2.4
    m.phaseTimer.control = "start"
end sub

sub EnterQualifyingLap()
    m.phase = "qualifying"
    HideBanner()
    m.offRoadLabel.visible = false
    m.onRoad = true
    m.wasOnRoad = true

    m.distance = 0.0
    m.phaseStartDistance = 0.0
    m.phaseTime = m.baseQualifyTime
    m.playerSpeed = 0.0
    m.playerScreenX = (m.screenWidth / 2) - (m.playerCarWidth / 2)
    m.playerCarGroup.translation = [m.playerScreenX, m.playerScreenY]

    trackFresh = []
    m.trackStepCurves = trackFresh
    m.curveGenCurrentValue = 0.0
    m.curveGenTargetValue = 0.0
    ' hold straight for the opening stretch (~1100 world units) before the
    ' procedural generator starts throwing curves - "races need to start
    ' with straight track and then get turns"
    m.curveGenStepsRemaining = 28
    RecomputeCurveOffsets()

    UpdateHud()
    PlayLoop(m.engineContent)
    m.tickTimer.control = "start"
end sub

sub EnterQualifyResult()
    m.phase = "qualify_result"
    m.tickTimer.control = "stop"
    StopAudio()

    frac = m.phaseTime / m.baseQualifyTime
    if frac < 0 then frac = 0
    if frac > 1 then frac = 1
    position = GetPositionText(frac)

    bonus = GetPositionBonus(frac)
    m.scoreFloat = m.scoreFloat + bonus
    m.score = Int(m.scoreFloat)
    UpdateHud()

    ShowBanner("QUALIFIED - " + position)
    m.phaseTimer.duration = 2.2
    m.phaseTimer.control = "start"
end sub

sub EnterRace()
    m.phase = "race"
    HideBanner()
    m.offRoadLabel.visible = false
    m.onRoad = true
    m.wasOnRoad = true

    m.stageLabel.text = "RACE " + m.raceNumber.ToStr() + "/" + m.totalRaces.ToStr()

    ' race 2 is faster, race 3 even faster, race 4 very fast
    mult = 1.0
    if m.raceNumber >= 1 and m.raceNumber <= m.raceSpeedMultipliers.Count()
        mult = m.raceSpeedMultipliers[m.raceNumber - 1]
    end if
    m.maxSpeed = m.maxSpeedBase * mult
    m.accel = m.accelBase * mult
    m.baseOpponentSpeed = m.opponentSpeedBase * mult

    m.distance = 0.0
    m.phaseStartDistance = 0.0
    ' each race is a little tighter on time than the last
    raceTime = m.raceTimeLimit - (m.raceNumber - 1) * 20
    if raceTime < 160 then raceTime = 160
    m.phaseTime = raceTime

    m.playerSpeed = 0.0
    m.playerScreenX = (m.screenWidth / 2) - (m.playerCarWidth / 2)
    m.playerCarGroup.translation = [m.playerScreenX, m.playerScreenY]

    trackFresh = []
    m.trackStepCurves = trackFresh
    m.curveGenCurrentValue = 0.0
    m.curveGenTargetValue = 0.0
    ' hold straight for the opening stretch (~1100 world units) before the
    ' procedural generator starts throwing curves - "races need to start
    ' with straight track and then get turns"
    m.curveGenStepsRemaining = 28
    RecomputeCurveOffsets()

    for each opp in m.opponents
        m.carsGroup.removeChild(opp.node)
    end for
    m.opponents = []
    m.opponentSpawnCooldown = 1.0
    m.carsPassed = 0

    UpdateHud()
    PlayLoop(m.engineContent)
    m.tickTimer.control = "start"
end sub

sub EnterRaceResult()
    m.phase = "race_result"
    m.tickTimer.control = "stop"
    StopAudio()

    ' finishing place mirrors the classic arcade rule: you start an 8-car
    ' field and move up one spot per car you actually overtake
    place = 8 - m.carsPassed
    if place < 1 then place = 1
    if place > 8 then place = 8
    m.raceQualifiedForNext = (place <= 4)

    m.scoreFloat = m.scoreFloat + 500
    m.score = Int(m.scoreFloat)
    UpdateHud()

    if m.raceQualifiedForNext
        ShowBanner("RACE " + m.raceNumber.ToStr() + " COMPLETE - " + GetOrdinalPlace(place))
    else
        ShowBanner("DIDN'T QUALIFY FOR NEXT RACE - " + GetOrdinalPlace(place))
    end if

    m.phaseTimer.duration = 2.6
    m.phaseTimer.control = "start"
end sub

sub EnterSeriesComplete()
    EndRace("ALL " + m.totalRaces.ToStr() + " RACES COMPLETE!", true)
end sub

sub onPhaseTimer()
    if m.phase = "qualify_intro"
        EnterQualifyingLap()
    else if m.phase = "qualify_result"
        EnterRace()
    else if m.phase = "race_result"
        if not m.raceQualifiedForNext
            EndRace("DIDN'T QUALIFY FOR NEXT RACE")
        else if m.raceNumber >= m.totalRaces
            EnterSeriesComplete()
        else
            m.raceNumber = m.raceNumber + 1
            EnterRace()
        end if
    end if
end sub

function GetPositionText(frac as float) as string
    if frac > 0.62
        return "1ST PLACE"
    else if frac > 0.40
        return "2ND PLACE"
    else if frac > 0.20
        return "3RD PLACE"
    else
        return "4TH PLACE"
    end if
end function

function GetOrdinalPlace(n as integer) as string
    suffix = "TH"
    if n = 1 then suffix = "ST"
    if n = 2 then suffix = "ND"
    if n = 3 then suffix = "RD"
    return n.ToStr() + suffix + " PLACE"
end function

function GetPositionBonus(frac as float) as integer
    if frac > 0.62
        return 1000
    else if frac > 0.40
        return 750
    else if frac > 0.20
        return 500
    else
        return 250
    end if
end function

sub EndRace(reasonText as string, isVictory = false as boolean)
    m.state = "gameover"
    m.tickTimer.control = "stop"
    StopAudio()
    HideBanner()
    m.offRoadLabel.visible = false

    m.gameOverTitle.text = reasonText
    if isVictory
        m.gameOverTitle.color = "0x6FE28AFF"
    else
        m.gameOverTitle.color = "0xFF5555FF"
    end if

    isNewHigh = false
    if m.score > m.highScore
        m.highScore = m.score
        SaveHighScore()
        isNewHigh = true
    end if

    scoreText = "SCORE: " + m.score.ToStr()
    if isNewHigh
        scoreText = scoreText + "  -  NEW HIGH SCORE!"
    end if
    m.gameOverScore.text = scoreText

    m.worldGroup.visible = false
    m.gameOverGroup.visible = true
end sub

'*************************************************************
'** Banners (stage-clear / crash messages)
'*************************************************************

sub ShowBanner(text as string)
    m.messageLabel.text = text
    m.messageLabel.visible = true
end sub

sub HideBanner()
    m.messageLabel.visible = false
end sub

sub onBannerTimer()
    HideBanner()
end sub

'*************************************************************
'** Fast tick - drives the whole race simulation
'*************************************************************

sub onTick()
    if m.state = "racing"
        if m.crashPaused
            UpdateCrashExplosion(0.03)
        else
            UpdateRacing()
        end if
    end if
end sub

sub UpdateRacing()
    dt = 0.03

    UpdatePlayerPhysics(dt)
    UpdateDistanceAndTrack(dt)
    UpdateRoadVisuals()
    if m.phase = "race"
        UpdateOpponents(dt)
    end if
    UpdateScore(dt)
    UpdateHud()

    distanceGoal = m.qualifyDistance
    if m.phase = "race" then distanceGoal = m.raceDistanceGoal

    if (m.distance - m.phaseStartDistance) >= distanceGoal
        if m.phase = "qualifying"
            EnterQualifyResult()
        else if m.phase = "race"
            EnterRaceResult()
        end if
        return
    end if

    m.phaseTime = m.phaseTime - dt
    if m.phaseTime <= 0
        m.phaseTime = 0
        if m.phase = "qualifying"
            EndRace("DID NOT QUALIFY")
        else if m.phase = "race"
            EndRace("DID NOT FINISH")
        end if
    end if
end sub

sub UpdatePlayerPhysics(dt as float)
    if m.steerLeftHeld
        m.playerScreenX = m.playerScreenX - m.steerSpeed * dt
    end if
    if m.steerRightHeld
        m.playerScreenX = m.playerScreenX + m.steerSpeed * dt
    end if
    m.playerScreenX = ClampF(m.playerScreenX, m.playerMinX, m.playerMaxX)

    point0 = GetRoadPointAtDistance(0)
    roadLeft = point0.centerX - point0.width / 2
    roadRight = point0.centerX + point0.width / 2
    playerCenterX = m.playerScreenX + m.playerCarWidth / 2
    m.onRoad = playerCenterX >= roadLeft and playerCenterX <= roadRight

    if m.onRoad and not m.wasOnRoad
        m.offRoadLabel.visible = false
        PlayLoop(m.engineContent)
    else if not m.onRoad and m.wasOnRoad
        m.offRoadLabel.visible = true
        PlayOneShot(m.offRoadContent)
    end if
    m.wasOnRoad = m.onRoad

    if not m.onRoad
        ' the grass fights you to a stop regardless of gas/brake
        m.playerSpeed = m.playerSpeed - m.offRoadDrag * dt
    else if m.brakeHeld
        m.playerSpeed = m.playerSpeed - m.brakeDecel * dt
    else
        ' gas is always on - see onKeyEvent
        m.playerSpeed = m.playerSpeed + m.accel * dt
    end if

    m.playerSpeed = ClampF(m.playerSpeed, 0.0, m.maxSpeed)
    m.playerCarGroup.translation = [m.playerScreenX, m.playerScreenY]
end sub

sub UpdateDistanceAndTrack(dt as float)
    m.distance = m.distance + m.playerSpeed * dt
    RecomputeCurveOffsets()
end sub

sub UpdateScore(dt as float)
    m.scoreFloat = m.scoreFloat + (m.playerSpeed * dt * 0.08)
    m.score = Int(m.scoreFloat)
end sub

sub UpdateHud()
    m.scoreLabel.text = "SCORE: " + m.score.ToStr()
    m.highScoreLabel.text = "HIGH: " + m.highScore.ToStr()
    m.livesLabel.text = "CARS: " + m.lives.ToStr()

    t = m.phaseTime
    if t < 0 then t = 0
    m.timeLabel.text = "TIME: " + Int(t).ToStr()

    mph = Int(m.playerSpeed / 3.2)
    m.speedLabel.text = mph.ToStr() + " MPH"
end sub

'*************************************************************
'** Crash handling - mirrors a hit-pause: freeze the world,
'** show a message, resume in the center lane after a beat.
'*************************************************************

sub Crash()
    if m.crashPaused then return

    m.lives = m.lives - 1
    StopAudio()
    PlayOneShot(m.crashContent)

    if m.lives <= 0
        m.livesLabel.text = "CARS: 0"
        EndRace("OUT OF CARS")
        return
    end if

    m.livesLabel.text = "CARS: " + m.lives.ToStr()
    m.crashPaused = true
    m.playerCarGroup.visible = false
    ShowBanner("CRASH!")

    m.crashElapsed = 0.0
    centerX = m.playerScreenX + (m.playerCarWidth / 2)
    centerY = m.playerScreenY + (m.playerCarHeight / 2)
    startSize = m.explosionBaseSize * 0.3
    m.explosionPoster.width = startSize
    m.explosionPoster.height = startSize
    m.explosionPoster.translation = [centerX - startSize / 2, centerY - startSize / 2]
    m.explosionPoster.opacity = 1.0
    m.explosionPoster.visible = true

    m.crashTimer.control = "start"
end sub

' Animates the explosion over the full 2-second crash pause: a fast
' ease-out scale-up burst that holds near full size, then fades out over
' the back half. Driven from onTick while m.crashPaused is true.
sub UpdateCrashExplosion(dt as float)
    m.crashElapsed = m.crashElapsed + dt
    t = m.crashElapsed / 2.0
    if t > 1.0 then t = 1.0

    ease = 1.0 - ((1.0 - t) * (1.0 - t) * (1.0 - t))
    scale = 0.3 + 1.3 * ease

    opacity = 1.0
    if t > 0.55
        fadeT = (t - 0.55) / 0.45
        if fadeT > 1.0 then fadeT = 1.0
        opacity = 1.0 - fadeT
    end if

    size = m.explosionBaseSize * scale
    centerX = m.playerScreenX + (m.playerCarWidth / 2)
    centerY = m.playerScreenY + (m.playerCarHeight / 2)

    m.explosionPoster.width = size
    m.explosionPoster.height = size
    m.explosionPoster.translation = [centerX - size / 2, centerY - size / 2]
    m.explosionPoster.opacity = opacity
end sub

sub onCrashTimer()
    m.crashPaused = false
    m.playerScreenX = (m.screenWidth / 2) - (m.playerCarWidth / 2)
    m.playerCarGroup.translation = [m.playerScreenX, m.playerScreenY]
    m.playerCarGroup.visible = true
    m.playerSpeed = m.playerSpeed * 0.4
    m.explosionPoster.visible = false

    HideBanner()

    if m.state = "racing"
        PlayLoop(m.engineContent)
    end if
end sub

'*************************************************************
'** Perspective road math
'**
'** The road is drawn as a stack of horizontal bands from the
'** horizon down to the bottom of the screen. Each band's width,
'** vertical position, and horizontal offset are derived from
'** "how far ahead" (in world units) it represents, using a
'** quadratic ease for perspective compression and a running
'** sum of procedurally generated track curvature for bends.
'** The same GetRoadPointAtDistance() helper positions the road
'** bands, opponent cars, and the on-road collision check, so
'** everything shares one projection.
'*************************************************************

function ClampF(val as float, minVal as float, maxVal as float) as float
    if val < minVal then return minVal
    if val > maxVal then return maxVal
    return val
end function

sub EnsureTrackGenerated(uptoWorldZ as float)
    neededSteps = Int(uptoWorldZ / m.curveStepLength) + 2

    while m.trackStepCurves.Count() < neededSteps
        if m.curveGenStepsRemaining <= 0
            choices = [-1.0, -0.5, 0.0, 0.0, 0.5, 1.0]
            m.curveGenTargetValue = choices[Rnd(choices.Count()) - 1]
            m.curveGenStepsRemaining = 10 + Rnd(15)
        end if

        m.curveGenCurrentValue = m.curveGenCurrentValue + (m.curveGenTargetValue - m.curveGenCurrentValue) * 0.15
        m.trackStepCurves.Push(m.curveGenCurrentValue)
        m.curveGenStepsRemaining = m.curveGenStepsRemaining - 1
    end while
end sub

function GetCurveValueAt(worldZ as float) as float
    idx = Int(worldZ / m.curveStepLength)
    if idx < 0 then idx = 0
    if idx >= m.trackStepCurves.Count()
        EnsureTrackGenerated(worldZ)
    end if
    if idx >= m.trackStepCurves.Count() then idx = m.trackStepCurves.Count() - 1
    return m.trackStepCurves[idx]
end function

' Recomputed once per tick: a prefix sum of curvature from the camera
' out to the draw distance, so per-band/per-car lookups are O(1).
sub RecomputeCurveOffsets()
    EnsureTrackGenerated(m.distance + m.viewDistance)

    startStep = Int(m.distance / m.curveStepLength)
    numSteps = Int(m.viewDistance / m.curveStepLength) + 2

    offsets = []
    running = 0.0
    for i = 0 to numSteps - 1
        stepIdx = startStep + i
        if stepIdx >= m.trackStepCurves.Count()
            EnsureTrackGenerated((stepIdx + 1) * m.curveStepLength)
        end if
        curveVal = m.trackStepCurves[stepIdx]
        running = running + curveVal * m.curveStepLength * m.curveStrength
        offsets.Push(running)
    end for

    m.curveOffsets = offsets
end sub

function GetCurveOffsetAt(aheadDistance as float) as float
    if m.curveOffsets.Count() = 0 then return 0.0

    idxFloat = aheadDistance / m.curveStepLength
    idx = Int(idxFloat)
    if idx < 0 then idx = 0
    if idx >= m.curveOffsets.Count() - 1 then return m.curveOffsets[m.curveOffsets.Count() - 1]

    frac = idxFloat - idx
    a = m.curveOffsets[idx]
    b = m.curveOffsets[idx + 1]
    return a + (b - a) * frac
end function

function GetRoadPointAtDistance(aheadDistance as float) as object
    t = aheadDistance / m.viewDistance
    if t > 1.0 then t = 1.0
    if t < 0.0 then t = 0.0
    ease = t * t

    y = m.bottomY - (m.bottomY - m.horizonY) * ease
    scale = 1.0 - ease * 0.93
    if scale < 0.02 then scale = 0.02
    width = m.maxRoadWidth * scale

    offset = GetCurveOffsetAt(aheadDistance)
    centerX = (m.screenWidth / 2) + offset * scale

    point = {}
    point.y = y
    point.scale = scale
    point.width = width
    point.centerX = centerX
    return point
end function

'*************************************************************
'** Road rendering (band pool created once, repositioned every
'** tick - never recreated, for performance)
'*************************************************************

sub InitRoadBands()
    m.roadBands = []
    for i = 0 to m.numBands - 1
        band = {}
        band.road = CreateObject("roSGNode", "Rectangle")
        band.rumbleL = CreateObject("roSGNode", "Rectangle")
        band.rumbleR = CreateObject("roSGNode", "Rectangle")
        band.dash = CreateObject("roSGNode", "Rectangle")

        m.roadGroup.appendChild(band.road)
        m.roadGroup.appendChild(band.rumbleL)
        m.roadGroup.appendChild(band.rumbleR)
        m.roadGroup.appendChild(band.dash)

        m.roadBands.Push(band)
    end for
end sub

sub UpdateRoadVisuals()
    for i = 0 to m.numBands - 1
        band = m.roadBands[i]
        nearDist = i * m.bandWorldLength
        farDist = (i + 1) * m.bandWorldLength

        nearPoint = GetRoadPointAtDistance(nearDist)
        farPoint = GetRoadPointAtDistance(farDist)

        topY = farPoint.y
        height = nearPoint.y - topY
        if height < 1 then height = 1

        centerX = nearPoint.centerX
        width = nearPoint.width
        if width < 2 then width = 2

        worldPos = m.distance + nearDist
        stripeIndex = Int(worldPos / m.stripeLen)
        parity = stripeIndex mod 2

        if parity = 0
            roadColor = m.roadColorA
            rumbleColor = m.rumbleColorA
            showDash = true
        else
            roadColor = m.roadColorB
            rumbleColor = m.rumbleColorB
            showDash = false
        end if

        band.road.color = roadColor
        band.road.translation = [centerX - width / 2, topY]
        band.road.width = width
        band.road.height = height

        rumbleW = width * 0.045
        if rumbleW < 3 then rumbleW = 3

        band.rumbleL.color = rumbleColor
        band.rumbleL.translation = [centerX - width / 2 - rumbleW, topY]
        band.rumbleL.width = rumbleW
        band.rumbleL.height = height

        band.rumbleR.color = rumbleColor
        band.rumbleR.translation = [centerX + width / 2, topY]
        band.rumbleR.width = rumbleW
        band.rumbleR.height = height

        if showDash and width > 40
            dashW = width * 0.03
            if dashW < 2 then dashW = 2
            band.dash.color = "0xFFFFFFFF"
            band.dash.width = dashW
            band.dash.height = height * 0.7
            band.dash.translation = [centerX - dashW / 2, topY + height * 0.15]
            band.dash.visible = true
        else
            band.dash.visible = false
        end if
    end for
end sub

'*************************************************************
'** Oncoming traffic
'*************************************************************

sub SpawnOpponent()
    node = CreateObject("roSGNode", "Group")
    car = CreateObject("roSGNode", "Poster")
    car.uri = m.opponentCarImages[Rnd(m.opponentCarImages.Count()) - 1]
    node.appendChild(car)
    m.carsGroup.appendChild(node)

    opp = {}
    opp.node = node
    opp.aheadDistance = m.viewDistance
    opp.lane = (Rnd(5) - 3) * 0.28
    opp.speed = m.baseOpponentSpeed + Rnd(Int(m.opponentSpeedVariance * 2)) - m.opponentSpeedVariance
    m.opponents.Push(opp)
end sub

function CheckOpponentCollision(opp as object) as boolean
    point = GetRoadPointAtDistance(0)
    oppCenterX = point.centerX + opp.lane * (point.width / 2)
    oppHalfWidth = (m.opponentCarWidth * point.scale) / 2

    playerCenterX = m.playerScreenX + (m.playerCarWidth / 2)
    playerHalfWidth = m.playerCarWidth / 2

    dist = Abs(oppCenterX - playerCenterX)
    return dist < (oppHalfWidth + playerHalfWidth) * 0.75
end function

sub PositionOpponent(opp as object)
    point = GetRoadPointAtDistance(opp.aheadDistance)
    scale = point.scale
    carW = m.opponentCarWidth * scale
    carH = m.opponentCarHeight * scale
    centerX = point.centerX + opp.lane * (point.width / 2)
    x = centerX - (carW / 2)
    y = point.y - carH

    opp.node.translation = [x, y]
    car = opp.node.GetChild(0)
    car.width = carW
    car.height = carH
end sub

sub UpdateOpponents(dt as float)
    m.opponentSpawnCooldown = m.opponentSpawnCooldown - dt
    if m.opponentSpawnCooldown <= 0 and m.opponents.Count() < m.maxOpponents
        SpawnOpponent()
        interval = m.opponentSpawnIntervalBase - (m.raceNumber - 1) * 0.15
        if interval < 0.7 then interval = 0.7
        m.opponentSpawnCooldown = interval + (Rnd(100) / 100.0)
    end if

    i = m.opponents.Count() - 1
    while i >= 0
        opp = m.opponents[i]
        closingSpeed = m.playerSpeed - opp.speed
        opp.aheadDistance = opp.aheadDistance - closingSpeed * dt

        removeThis = false

        if opp.aheadDistance <= m.carCollisionDistance and CheckOpponentCollision(opp)
            removeThis = true
            m.carsGroup.removeChild(opp.node)
            m.opponents.Delete(i)
            Crash()
        else if opp.aheadDistance <= m.carPassDistance
            ' fell behind you - a genuine overtake
            removeThis = true
            m.carsGroup.removeChild(opp.node)
            m.opponents.Delete(i)
            m.carsPassed = m.carsPassed + 1
        else if opp.aheadDistance > m.viewDistance * 1.15
            ' pulled away ahead of you - not a pass
            removeThis = true
            m.carsGroup.removeChild(opp.node)
            m.opponents.Delete(i)
        end if

        if not removeThis
            PositionOpponent(opp)
        end if

        i = i - 1
    end while
end sub
