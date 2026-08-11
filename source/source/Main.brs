'*************************************************************
'** Pavement Pursuit
'*************************************************************

sub Main()
    screen = CreateObject("roSGScreen")
    port = CreateObject("roMessagePort")
    screen.setMessagePort(port)

    scene = screen.CreateScene("GameScene")
    scene.ObserveFieldScoped("quitRequested", port)
    screen.show()

    while true
        msg = wait(0, port)
        msgType = type(msg)
        if msgType = "roSGScreenEvent"
            if msg.isScreenClosed() then return
        else if msgType = "roSGNodeEvent"
            if msg.GetField() = "quitRequested" and msg.GetData() = true
                screen.Close()
            end if
        end if
    end while
end sub
