# Tests of the scripts in scripts/: the recorder, the watchdog, the macOS jobs,
# and the check of the live feed. The live feed is the fake Jetstream server of
# test/jetstream_server.jl, so no test connects to Bluesky.
using Test, JSON

# the scripts run their command only when Julia was started with the script, so
# each script can be loaded into a module of its own -
module RecordScript
    include(joinpath(@__DIR__, "..", "scripts", "record.jl"))
end
module WatchdogScript
    include(joinpath(@__DIR__, "..", "scripts", "watchdog.jl"))
end
module CheckFeedScript
    include(joinpath(@__DIR__, "..", "scripts", "check_feed.jl"))
end

"""
    printed(action::Function) -> Tuple{Any,String}

Call `action` and return its result with what it printed to `stdout` and `stderr`.
"""
function printed(action::Function)::Tuple{Any,String}

    path = tempname()
    result = nothing
    open(path, "w") do io
        redirect_stdout(io) do
            redirect_stderr(io) do
                result = action()
            end
        end
    end

    return (result, read(path, String))
end

"""
    saved_lines(data_dir::String) -> Int

The number of lines in the files of `matched/` in `data_dir`.
"""
function saved_lines(data_dir::String)::Int

    folder = joinpath(data_dir, "matched")
    if (isdir(folder) == false)
        return 0
    end
    count = 0
    for name in readdir(folder)
        count += length(readlines(joinpath(folder, name)))
    end

    return count
end

"""
    start_record_script(root::String, address::String) -> Base.Process

Start `scripts/record.jl` in a process of its own, for the root folder `root`,
with a client whose live feed is the fake Jetstream server at `address`.
"""
function start_record_script(root::String, address::String)::Base.Process

    script = joinpath(dirname(@__DIR__), "scripts", "record.jl")
    driver = joinpath(mktempdir(), "driver.jl")
    write(driver, "include(ARGS[1]);\n" *
        "exit(main(ARGS[2], String[]; client = BlueskyClient(jetstream_url = ARGS[3])));\n")
    command = `$(package_julia()) $driver $script $root $address`

    return run(pipeline(ignorestatus(command); stdout = devnull, stderr = devnull); wait = false)
end

"""
    signal_run(signal::Integer, during_connection::Bool) -> NamedTuple

Start `scripts/record.jl` in a process of its own against a fake Jetstream
server, send `signal` to the process, and wait for the process to end. With
`during_connection`, the signal arrives while posts stream in; otherwise, it
arrives during the third wait between connections that the server drops.

### Returns
- `NamedTuple`: with the fields `started` (whether the recorder reached the moment of the signal), `ended` (whether the process ended), `signal` (the signal that ended the process, `0` for a process that exited by itself), `code` (the exit code), `state` (the state of the last heartbeat), `locked` (whether `state/recorder.pid` is still there), and `log` (the log of the recorder).
"""
function signal_run(signal::Integer, during_connection::Bool)::NamedTuple

    dir = mktempdir()
    root = mktempdir()
    mkpath(joinpath(root, "config"))
    write(joinpath(root, "config", "settings.toml"), "data_dir = $(repr(dir))\nwarn_free_gb = 0\nstop_free_gb = 0\n")
    write(joinpath(root, "config", "filters.toml"), "keywords = [\"nfl\"]\n")
    plans = Any[:drop for _ in 1:50]
    if (during_connection == true)
        plans = Any[:posts]
    end
    fake = FakeJetstream(plans)
    server, address = start_jetstream(fake)
    process = start_record_script(root, address)

    started = false
    ended = false
    try
        if (during_connection == true)
            started = wait_until(() -> saved_lines(dir) >= 20; seconds = 120.0)
        else
            started = wait_until(() -> length(fake.urls) >= 3; seconds = 120.0)
        end
        sleep(0.5)
        kill(process, signal)
        ended = wait_until(() -> process_exited(process); seconds = 60.0)
    finally
        if (process_running(process) == true)
            kill(process, Base.SIGKILL)
        end
        wait(process)
        close(server)
    end

    log = ""
    if (isfile(joinpath(dir, "logs", "recorder.log")) == true)
        log = read(joinpath(dir, "logs", "recorder.log"), String)
    end
    state = ""
    if (isfile(joinpath(dir, "state", "heartbeat.json")) == true)
        state = heartbeat(dir)["state"]
    end

    return (started = started, ended = ended, signal = process.termsignal, code = process.exitcode,
        state = state, locked = isfile(joinpath(dir, "state", "recorder.pid")), log = log)
end

"""
    fake_launchctl(folder::String) -> String

Write a fake `launchctl` into `folder` and return `folder`. The fake appends its
arguments to the file named by the environment variable `LAUNCHCTL_LOG`. Its `print` command reports a loaded job
when the environment variable `FAKE_LOADED` is `1`, and its `bootstrap` command fails for a job file
whose path holds the text of the environment variable `FAKE_FAIL`.
"""
function fake_launchctl(folder::String)::String

    path = joinpath(folder, "launchctl")
    write(path, """
        #!/bin/bash
        echo "\$*" >> "\$LAUNCHCTL_LOG"
        if [ "\$1" = "print" ]; then
          if [ "\${FAKE_LOADED:-0}" = "1" ]; then
            echo "    state = running"
            exit 0
          fi
          exit 113
        fi
        if [ "\$1" = "bootstrap" ] && [ -n "\${FAKE_FAIL:-}" ]; then
          case "\$3" in *"\$FAKE_FAIL"*) exit 5 ;; esac
        fi
        exit 0
        """)
    chmod(path, 0o755)

    return folder
end

"""
    checkout_copy(; settings = nothing) -> String

A folder that holds a copy of `scripts/launchd.sh`, and `config/settings.toml`
with the text `settings` when it is given.
"""
function checkout_copy(; settings = nothing)::String

    checkout = mktempdir()
    mkpath(joinpath(checkout, "scripts"))
    cp(joinpath(dirname(@__DIR__), "scripts", "launchd.sh"), joinpath(checkout, "scripts", "launchd.sh"))
    if (isnothing(settings) == false)
        mkpath(joinpath(checkout, "config"))
        write(joinpath(checkout, "config", "settings.toml"), settings)
    end

    return checkout
end

@testset "scripts: record.jl" begin

    fake = FakeJetstream(Any[])
    server, address = start_jetstream(fake)
    client = test_client("http://127.0.0.1:1"; jetstream_url = address)
    root = recorder_root(; settings = "data_dir = \"out\"\nwarn_free_gb = 0\nstop_free_gb = 0\n")
    data = joinpath(root, "out")
    lock_file = joinpath(data, "state", "recorder.pid")

    # a run of zero seconds starts and finishes -
    code, text = printed(() -> RecordScript.main(root, ["0"]; client = client))
    @test code == 0
    @test heartbeat(data)["state"] == "finished"
    @test isfile(lock_file) == false
    @test occursin("Recorder finished.", text)

    # a filter file with no keywords halts: the exit code 0, so launchd does not start the recorder again -
    write(joinpath(root, "config", "filters.toml"), "keywords = []\n")
    code, text = printed(() -> RecordScript.main(root, ["0"]; client = client))
    @test code == 0
    @test heartbeat(data)["state"] == "halted"
    @test isfile(lock_file) == false

    # an argument that is not a number of seconds halts, and the message gives the command -
    for argument in ["soon", "-5", "NaN", "Inf"]
        code, text = printed(() -> RecordScript.main(root, [argument]; client = client))
        @test code == 0
        @test occursin("julia --project=. --startup-file=no scripts/record.jl 120", text)
    end

    # a lock file of the old recorder that names a dead process does not keep the folder -
    write(joinpath(root, "config", "filters.toml"), "keywords = [\"nfl\"]\n")
    write(lock_file, "99999999\n")
    code, text = printed(() -> RecordScript.main(root, ["0"]; client = client))
    @test code == 0
    @test heartbeat(data)["state"] == "finished"
    @test isfile(lock_file) == false

    # Codex 7: no settings file, and a finished heartbeat in data/ under the root -
    bare = mktempdir()
    BlueskySDK._write_heartbeat!(joinpath(bare, "data"), Dict{String,Any}("state" => "finished"))
    code, text = printed(() -> RecordScript.main(bare, String[]; client = client))
    @test code == 0
    @test heartbeat(joinpath(bare, "data"))["state"] == "halted"
    @test occursin("settings.toml", text)

    # Codex 7: a data folder that another process holds is a halt with the exit code 75,
    # and the heartbeat of the other process is left as it is -
    held = recorder_root()
    held_data = joinpath(held, "data")
    BlueskySDK._write_heartbeat!(held_data, Dict{String,Any}("state" => "connected"))
    before = read(BlueskySDK._heartbeat_path(held_data), String)
    holder = hold_lock(held_data)
    try
        code, text = printed(() -> RecordScript.main(held, String[]; client = client))
        @test code == 75
        @test read(BlueskySDK._heartbeat_path(held_data), String) == before
    finally
        kill(holder, Base.SIGKILL)
        wait(holder)
    end

    close(server)
end

@testset "scripts: Control+C and kill end record.jl as a stopped run" begin

    # Codex 9: Julia calls the exit function of the recorder on either signal. The exit function
    # writes the heartbeat of a stopped run, gives the lock back, and ends the process with 0 -
    if (Sys.iswindows() == false)
        for (signal, during_connection) in [(Base.SIGINT, true), (Base.SIGINT, false),
            (Base.SIGTERM, true), (Base.SIGTERM, false)]
            @testset "signal $(signal), during a connection: $(during_connection)" begin
                result = signal_run(signal, during_connection)
                @test result.started == true
                @test result.ended == true
                @test result.signal == 0
                @test result.code == 0
                @test result.state == "stopped"
                @test result.locked == false
                @test occursin("INFO Stopped: the Julia process is exiting.", result.log)
                @test occursin("ERROR", result.log) == false
            end
        end
    end
end

@testset "scripts: watchdog.jl" begin

    # the data folder of config/settings.toml, with the heartbeat of a stopped run -
    root = recorder_root()
    dir = joinpath(root, "data")
    BlueskySDK._write_atomic(BlueskySDK._heartbeat_path(dir), "{\"state\": \"stopped\", \"unix\": 1.0}\n")
    code, text = printed(() -> WatchdogScript.main(root, String[]))
    @test code == 0
    @test occursin("data folder" * " "^16 * dir, text)
    @test occursin("state            stopped", text)
    @test occursin("\nHEALTHY\n", text)

    # a halted recorder -
    BlueskySDK._write_atomic(BlueskySDK._heartbeat_path(dir),
        "{\"state\": \"halted\", \"unix\": 1.0, \"reason\": \"Halted: Disk is full.\"}\n")
    code, text = printed(() -> WatchdogScript.main(root, String[]))
    @test code == 1
    @test occursin("Halted: Disk is full.", text)
    @test occursin("\nUNHEALTHY\n", text)

    # a data folder named as the argument is checked in place of the data folder of the settings -
    other = mktempdir()
    BlueskySDK._write_atomic(BlueskySDK._heartbeat_path(other), "{\"state\": \"finished\", \"unix\": 1.0}\n")
    code, text = printed(() -> WatchdogScript.main(root, [other]))
    @test code == 0
    @test occursin("data folder" * " "^16 * other, text)

    # no settings file: data/ under the root, which has no heartbeat here -
    bare = mktempdir()
    code, text = printed(() -> WatchdogScript.main(bare, String[]))
    @test code == 1
    @test occursin(joinpath(bare, "data", "state", "heartbeat.json"), text)

    # Codex 7: a settings file that is not TOML is unhealthy, with the parse error, and no exception -
    mkpath(joinpath(bare, "config"))
    write(joinpath(bare, "config", "settings.toml"), "data_dir = [\n")
    code, text = printed(() -> WatchdogScript.main(bare, String[]))
    @test code == 1
    @test occursin(joinpath(bare, "config", "settings.toml"), text)
    @test occursin("not valid TOML", text)
    @test occursin("\nUNHEALTHY\n", text)

    # a data_dir that is not text -
    write(joinpath(bare, "config", "settings.toml"), "data_dir = 5\n")
    code, text = printed(() -> WatchdogScript.main(bare, String[]))
    @test code == 1
    @test occursin("data_dir", text)
    # finding 14 of the review of 2026-12-16: a settings file that cannot be read is unhealthy, with no exception -
    chmod(joinpath(bare, "config", "settings.toml"), 0o000)
    try
        code, text = printed(() -> WatchdogScript.main(bare, String[]))
        @test code == 1
        @test occursin(joinpath(bare, "config", "settings.toml"), text)
        @test occursin("\nUNHEALTHY\n", text)
    finally
        chmod(joinpath(bare, "config", "settings.toml"), 0o644)
    end
end

@testset "scripts: launchd.sh" begin

    julia = joinpath(Sys.BINDIR, "julia")
    if (Sys.iswindows() == false)

        # a checkout whose path holds characters that XML reserves -
        parent = mktempdir()
        checkout = joinpath(parent, "R&D <1>")
        mkpath(joinpath(checkout, "scripts"))
        cp(joinpath(dirname(@__DIR__), "scripts", "launchd.sh"), joinpath(checkout, "scripts", "launchd.sh"))
        shown = read(setenv(`bash $(joinpath(checkout, "scripts", "launchd.sh")) show`,
            merge(ENV, Dict("JULIA" => julia))), String)
        @test occursin("R&amp;D &lt;1&gt;/scripts/record.jl</string>", shown)
        @test occursin("R&amp;D &lt;1&gt;/scripts/watchdog.jl</string>", shown)
        @test occursin("R&D", shown) == false
        files = split(shown, "<?xml"; keepempty = false)
        @test length(files) == 2
        if (isnothing(Sys.which("plutil")) == false)
            for file in files
                lint = pipeline(pipeline(IOBuffer("<?xml" * file), `plutil -lint -`); stdout = devnull)
                @test success(lint) == true
            end
        end

        # Codex 17: the job logs go to the logs/ folder of the data folder of config/settings.toml -
        checkout = checkout_copy(; settings = "data_dir = \"elsewhere\"\nwarn_free_gb = 10\nstop_free_gb = 2\n")
        shown = read(setenv(`bash $(joinpath(checkout, "scripts", "launchd.sh")) show`,
            merge(ENV, Dict("JULIA" => julia))), String)
        @test occursin("$(joinpath(checkout, "elsewhere", "logs"))/recorder.out.log</string>", shown)
        @test occursin("$(joinpath(checkout, "elsewhere", "logs"))/watchdog.log</string>", shown)

        # Codex 22: the status command exits with the answer of the watchdog when both jobs are loaded -
        script = joinpath(dirname(@__DIR__), "scripts", "launchd.sh")
        fakes = fake_launchctl(mktempdir())
        calls = joinpath(mktempdir(), "launchctl.log")
        loaded = merge(ENV, Dict("JULIA" => julia, "PATH" => fakes * ":" * ENV["PATH"],
            "LAUNCHCTL_LOG" => calls, "FAKE_LOADED" => "1"))
        dir = mktempdir()
        BlueskySDK._write_atomic(BlueskySDK._heartbeat_path(dir), "{\"state\": \"halted\", \"unix\": 1.0}\n")
        status = run(pipeline(ignorestatus(setenv(`bash $(script) status $(dir)`, loaded)); stdout = devnull, stderr = devnull))
        @test status.exitcode == 1
        BlueskySDK._write_atomic(BlueskySDK._heartbeat_path(dir), "{\"state\": \"stopped\", \"unix\": 1.0}\n")
        status = run(pipeline(ignorestatus(setenv(`bash $(script) status $(dir)`, loaded)); stdout = devnull, stderr = devnull))
        @test status.exitcode == 0

        # a job that is not loaded makes the status command exit with 1, even for a healthy recorder -
        unloaded = merge(loaded, Dict("FAKE_LOADED" => "0"))
        status = run(pipeline(ignorestatus(setenv(`bash $(script) status $(dir)`, unloaded)); stdout = devnull, stderr = devnull))
        @test status.exitcode == 1

        # a command that the script does not know -
        status = run(pipeline(ignorestatus(`bash $(script) restart`); stdout = devnull, stderr = devnull))
        @test status.exitcode == 2

        # Codex 18: a start that fails puts the earlier job files back -
        if (Sys.isapple() == true)
            home = mktempdir()
            agents = joinpath(home, "Library", "LaunchAgents")
            mkpath(agents)
            recorder_job = joinpath(agents, "edu.cornell.dsai.bluesky-recorder.plist")
            watchdog_job = joinpath(agents, "edu.cornell.dsai.bluesky-watchdog.plist")
            write(recorder_job, "the earlier recorder job\n")
            write(watchdog_job, "the earlier watchdog job\n")
            checkout = checkout_copy(; settings = "data_dir = \"data\"\nwarn_free_gb = 10\nstop_free_gb = 2\n")
            calls = joinpath(mktempdir(), "launchctl.log")
            failing = merge(ENV, Dict("JULIA" => julia, "PATH" => fakes * ":" * ENV["PATH"], "HOME" => home,
                "LAUNCHCTL_LOG" => calls, "FAKE_FAIL" => "bluesky-watchdog"))
            status = run(pipeline(ignorestatus(setenv(`bash $(joinpath(checkout, "scripts", "launchd.sh")) install`, failing));
                stdout = devnull, stderr = devnull))
            @test status.exitcode != 0
            lines = readlines(calls)
            started = findfirst(line -> startswith(line, "bootstrap") && occursin("bluesky-recorder", line), lines)
            stopped = findlast(line -> startswith(line, "bootout") && occursin("bluesky-recorder", line), lines)
            @test isnothing(started) == false
            @test isnothing(stopped) == false
            if (isnothing(started) == false && isnothing(stopped) == false)
                @test stopped > started
            end
            @test read(recorder_job, String) == "the earlier recorder job\n"
            @test read(watchdog_job, String) == "the earlier watchdog job\n"
        end
    end
end

@testset "scripts: check_feed.jl" begin

    # Codex 23 -
    verdict = CheckFeedScript.resume_verdict(77, 77, String[])
    @test occursin("sent the event at position 77 again", verdict)
    verdict = CheckFeedScript.resume_verdict(77, nothing, String[])
    @test occursin("inconclusive", verdict)
    verdict = CheckFeedScript.resume_verdict(77, 80, ["ConsumerTooSlow"])
    @test occursin("80", verdict)
    @test occursin("ConsumerTooSlow", verdict)
end
