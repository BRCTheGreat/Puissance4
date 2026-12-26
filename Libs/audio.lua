local audio = {}

local function close(source)
    if source then source.close() end
end

local function open(path)
    if type(path) ~= "string" or #path == 0 then
        error("La source audio doit etre un chemin ou une URL non vide.", 3)
    end
    if path:match("^https?://") then
        if type(http) ~= "table" or type(http.get) ~= "function" then
            error("L'API HTTP est indisponible pour lire " .. path, 3)
        end
        local response, err, failedResponse = http.get(path, nil, true)
        if not response then
            if failedResponse then failedResponse.close() end
            error("Impossible de telecharger " .. path .. " : " .. tostring(err), 3)
        end
        return response
    end
    if type(fs) ~= "table" or type(fs.open) ~= "function" then
        error("L'API de fichiers est indisponible pour lire " .. path, 3)
    end
    local file, err = fs.open(path, "rb")
    if not file then error("Impossible d'ouvrir " .. path .. " : " .. tostring(err), 3) end
    return file
end

local function validate(speaker, source, options)
    if type(speaker) ~= "table" or type(speaker.playAudio) ~= "function" then
        error("Un haut-parleur compatible playAudio est requis.", 3)
    end
    if type(source) ~= "string" or #source == 0 then
        error("La source audio doit etre un chemin ou une URL non vide.", 3)
    end
    if options == nil then options = {} end
    if type(options) ~= "table" then error("Les options audio doivent etre une table.", 3) end
    local volume = options.volume
    if volume == nil then volume = 1 end
    if type(volume) ~= "number" or volume ~= volume or volume < 0 or volume > 3
        or volume == math.huge then
        error("Le volume doit etre compris entre 0 et 3.", 3)
    end
    if options.loop ~= nil and type(options.loop) ~= "boolean" then
        error("L'option loop doit etre un booleen.", 3)
    end
    if options.yield ~= nil and type(options.yield) ~= "function" then
        error("L'option yield doit etre une fonction.", 3)
    end
    return volume, options.loop or false, options.yield
end

function audio.play(speaker, source, options)
    local volume, loop, yieldDecode = validate(speaker, source, options)
    if type(os.pullEvent) ~= "function" or type(peripheral.getName) ~= "function" then
        error("Les API d'evenements et de peripheriques sont requises pour lire l'audio.", 2)
    end
    local decoderApi = require("cc.audio.dfpwm")
    local speakerName = peripheral.getName(speaker)
    if type(speakerName) ~= "string" then error("Nom de haut-parleur introuvable.", 2) end

    local currentSource, submitted = nil, false
    local ok, err = pcall(function()
        repeat
            currentSource = open(source)
            local decoder = decoderApi.make_decoder()
            local played = false
            while true do
                local chunk = currentSource.read(16 * 1024)
                if not chunk or #chunk == 0 then break end
                played = true
                local samples
                if yieldDecode and #chunk > 1024 then
                    samples = {}
                    local length = 0
                    for offset = 1, #chunk, 1024 do
                        local part = decoder(chunk:sub(offset, offset + 1023))
                        for i = 1, #part do samples[length + i] = part[i] end
                        length = length + #part
                        if offset + 1024 <= #chunk then yieldDecode() end
                    end
                else
                    samples = decoder(chunk)
                end
                local accepted = speaker.playAudio(samples, volume)
                while not accepted do
                    repeat
                        local event, name = os.pullEvent("speaker_audio_empty")
                    until event == "speaker_audio_empty" and name == speakerName
                    accepted = speaker.playAudio(samples, volume)
                end
                submitted = true
            end
            if not played then error("Le fichier audio est vide : " .. source, 0) end
            local finishedSource = currentSource
            currentSource = nil
            finishedSource.close()
        until not loop

        repeat
            local event, name = os.pullEvent("speaker_audio_empty")
        until event == "speaker_audio_empty" and name == speakerName
    end)

    local closeOk, closeErr = pcall(close, currentSource)
    if not ok then
        if submitted and type(speaker.stop) == "function" then
            pcall(function() speaker.stop() end)
        end
        error(err, 0)
    end
    if not closeOk then error(closeErr, 0) end
end

function audio.stop(speaker)
    if type(speaker) ~= "table" or type(speaker.stop) ~= "function" then
        error("Un haut-parleur compatible stop est requis.", 2)
    end
    speaker.stop()
end

return audio
