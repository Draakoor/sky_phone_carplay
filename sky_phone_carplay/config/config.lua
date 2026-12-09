Config = {}

-- Use a provider from README.md or 'auto' to detect a running provider.
Config.Notify = 'ox_lib'
Config.Progress = 'ox_circle'

Config.CarPlay = {
    Enabled = true,
    Framework = 'auto', -- auto, esx, qb or qbox
    Command = 'carplay',
    Key = 'F6',
    FocusKey = 'LMENU', -- Left Alt
    MiniPlayerEnabled = true,
    AudioDistance = 20.0,
    AudioPositionInterval = 100, -- ms between cabin volume updates
    InstallerItem = 'radioinstaller', -- reusable
    Item = 'carplay', -- consumed on successful installation
    MechanicJobs = { mechanic = 0 }, -- job name = minimum grade
    InstallDuration = 10000, -- ms
    InstallDistance = 3.0,
    RequireOwnedVehicle = true,
    OwnedTable = nil, -- defaults to owned_vehicles (ESX) or player_vehicles (QB/Qbox)
    OwnedPlateColumn = 'plate',
    FuelResource = 'lc_fuel', -- optional GetFuel export
    Autopilot = {
        Enabled = true,
        Command = 'carplay_autopilot',
        Key = 'F7',
        MaxSpeed = 100.0, -- km/h
        DriveStyle = 786859,
        StopRange = 8.0
    }
}
