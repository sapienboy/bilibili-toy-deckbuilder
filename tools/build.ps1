param(
    [string]$Godot = $env:GODOT,
    [switch]$WebOnly,
    [switch]$Focused,
    [switch]$WithProofs
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $Godot) {
    $portable = Join-Path $root '.work/godot/Godot_v4.5.1-stable_win64_console.exe'
    if (Test-Path -LiteralPath $portable) { $Godot = $portable } else { $Godot = 'godot' }
}
function Invoke-WhalefallEngine {
    param([string[]]$Options, [string]$Name, [string]$Project='game')
    $log = Join-Path $root ('.work/build-logs/' + $Name + '.log')
    $ErrorActionPreference = 'Continue'
    & $Godot --headless --path $Project @Options > $log 2>&1
    $status = $LASTEXITCODE
    $output = Get-Content -LiteralPath $log
    $errors = $output | Select-String -Pattern 'SCRIPT ERROR|SHADER ERROR|^ERROR:|Parse Error|^FAIL |Missing keeper sheet'
    if ($status -ne 0 -or $errors) {
        $output | Select-Object -Last 48 | Write-Output
        throw "Godot failed ($status) $Name; see $log"
    }
    Write-Output "OK $Name"
    $output | Where-Object { $_ -notmatch '^\[|^Godot Engine|^\s*$' } | Select-Object -Last 2 | Write-Output
}
function Invoke-WhalefallProof {
    param([string]$Name)
    $folder = Join-Path $root ('.work/proofs/' + $Name)
    New-Item -ItemType Directory -Force -Path $folder | Out-Null
    $options = @('--path','game','--disable-vsync','--position','-4200,-4600','--resolution','550x350',
        '--audio-driver','Dummy','--rendering-method','gl_compatibility',
        '--script',("res://tests/" + $Name + ".gd"),'--',('"' + $folder + '"'))
    $process = Start-Process -FilePath $Godot -ArgumentList $options -WindowStyle Hidden -PassThru -Wait -RedirectStandardOutput "$folder/output.log" -RedirectStandardError "$folder/err.log"
    Get-Content -LiteralPath "$folder/output.log" -Encoding UTF8 -Tail 4
    $errors = Get-Content -LiteralPath "$folder/err.log" -Encoding UTF8 | Select-String 'SCRIPT ERROR|SHADER ERROR|^ERROR:|^FAIL |Missing keeper sheet'
    if ($process.ExitCode -ne 0 -or $errors) { throw "Visual review failed: $Name; see $folder" }
}
function Initialize-WhalefallFonts {
    # Godot 4.5.1 on Windows can race when several fonts need import.
    # Keep the same res:// path while importing them separately in
    # isolated, disposable projects. Copy only matching font cache entries.
    $cache = Join-Path $root 'game/.godot/imported'
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    foreach ($family in @('TideSerif','TideBrush','TideKai','TideTitle')) {
        $source = Join-Path $root ('game/assets/fonts/' + $family + '.ttf')
        $hash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
        $folder = Join-Path $root ('.work/font-cache/' + $family + '-' + $hash.Substring(0,12))
        New-Item -ItemType Directory -Path "$folder/assets/fonts" -Force | Out-Null
        [IO.File]::WriteAllText("$folder/project.godot","config_version=5",[Text.UTF8Encoding]::new($false))
        foreach ($suffix in @('', '.import')) {
            $dest = Join-Path "$folder/assets/fonts" ($family + '.ttf' + $suffix)
            Copy-Item -LiteralPath ($source + $suffix) -Destination $dest -Force
        }
        Invoke-WhalefallEngine -Project $folder -Options @('--import') -Name $family
        $output = Get-ChildItem -LiteralPath "$folder/.godot/imported" -File | Where-Object { $_.Name -match ('^' + $family + '\.ttf-[a-f0-9]+\.(fontdata|md5)$') -and $_.Length -gt 0 }
        if ($output.Count -ne 2) { throw "Missing imported $family" }
        foreach ($file in $output) { Copy-Item -LiteralPath $file.FullName -Destination (Join-Path $cache $file.Name) -Force }
    }
}
Push-Location -LiteralPath $root
try {
    $env:PYTHONUTF8='1'
    New-Item -ItemType Directory -Force -Path 'build/web','.work/build-logs' | Out-Null
    python tools/asset_gate.py
    if ($LASTEXITCODE -ne 0) { throw 'Resolve asset review items before export.' }
    Initialize-WhalefallFonts
    Invoke-WhalefallEngine -Options @('--import') -Name 'import'
    Invoke-WhalefallEngine -Options @('--script',(Join-Path $root 'tools/catalog.gd'),'--','--check') -Name 'catalog'
    # 0.9 exercises the live deck, paired orders and shared impact timing. The previous
    # long balance routes below still include historical inputs.
    $targeted = @('foundation_test','voice_test','clarity_test','card_feedback_test','card_tradeoffs_test','pair_moments_test','power_set_test','combat_test','arts_test','print_only_test',
        'formation_test','hazard_orders_test','encounter_marks_test','contact_gauge_test','hit_figures_test',
        'keeper_gifts_test','keeper_gift_edges_test','rarity_pool_test','battle_restart_test','save_slots_test',
        'motion_review','score_test','foley_test','soundstage_test','courier_rhythm_test','courier_choices_test','counterplay_test','enemy_test','trial_locks_test','trial_rules_test','tide_rules_test','courier_routes_test','first_crossing_test','progression_test','keeper_life_test','keeper_round_test','day_seal_test','patrol_route_test','shore_offer_test','shore_gifts_test','lab_rules_test','lab_store_test','lab_extremes_test')
    $checks = if ($Focused) { $targeted } else { @('clarity_test','card_feedback_test','card_tradeoffs_test','pair_moments_test','foundation_test','voice_test','trial_locks_test','trial_rules_test','tide_rules_test','trial_campaign','combat_test','arts_test','build_paths','character_review',
        'power_set_test','print_only_test','courier_pairs_test','harbour_pairs_test','hand_order_test','next_hand_test','battle_restart_test','enemy_test','formation_test','variants_test','star_reseal_test','hazard_orders_test','encounter_marks_test','hazard_review','master_orders_test','ascension_test',
        'sanctum_test','keeper_review','motion_review','breath_review','score_test','foley_test','soundstage_test','progression_test',
        'voyage_test','integration_test','save_slots_test','mail_in_transit_test','shore_secrets_test','shore_priority_test','shore_threads_test','shore_gifts_test','thread_cards_test','lampfish_review','single_face_test','contact_gauge_test','hit_figures_test','day_seal_test','keeper_gifts_test','keeper_gift_edges_test','rarity_pool_test','level_review','pace_review') }
    foreach ($suite in $checks) {
        $options = @('--script',("res://tests/" + $suite + ".gd"))
        if ($suite -in @('combat_test','arts_test','voyage_test')) { $options += @('--','--focused') }
        if ($suite -eq 'soundstage_test') { $options += @('--','--strict-audio') }
        Invoke-WhalefallEngine -Options $options -Name $suite
    }
    if ($WithProofs) {
        $proofs = if ($Focused) { @('pair_review','clarity_review','card_light_review','press_review','paper_review','courier_faces_review','keeper_bars_review','guild_review','confluence_review','harbor_hud_review','shore_offer_review','passage_review','difficulty_ui_review','talent_read_review','keeper_stage_review','manual_review','relic_review','card_read_review','chart_ink_review','lab_review','turn_handoff_review','interaction_review') } else { @('pair_review','clarity_review','card_light_review','screen_test','illustration_review','continuity_review','interaction_review','chart_ink_review','condition_review',
            'energy_review','type_review','relic_review','hand_lift_review','hand_motion_review','hazard_hand_review','hazard_motion_review','arrival_review','talent_read_review','card_read_review','order_motion_review','stage_take','studio_review','keeper_review',
            'dragon_break_review','breath_review','keeper_damage_review','print_review',
            'save_desk_review','keeper_retry_review','manual_review','difficulty_ui_review','display_review','desktop_parts_review','diorama_review','harbour_review','sea_breeze_review','figure_print_test','landscape_review','impact_light_review','courier_light_review','visitor_light_review','contact_gauge_review','turn_handoff_review','thread_cards_review','mist_review','mist_archive_review','keeper_stage_review','last_chapter_review','seal_stage_review','chart_extend_review','pocket_type_review','shore_review','lampfish_review','first_voyage_review','cinema_review') }
        foreach ($suite in $proofs) {
            Invoke-WhalefallProof $suite
        }
    }
    Invoke-WhalefallEngine -Options @('--export-release','Web','../build/web/index.html') -Name 'web'
    python tools/bundle.py
    if ($LASTEXITCODE -ne 0) { throw 'Web size or ZIP verification failed.' }
    if (-not $WebOnly) {
        Invoke-WhalefallEngine -Options @('--script',(Join-Path $root 'tools/windows_icon.gd')) -Name 'icon'
        Invoke-WhalefallEngine -Options @('--export-release','Windows','../.work/WhalefallPost-raw.exe') -Name 'windows'
        python tools/windows_brand.py .work/WhalefallPost-raw.exe build/WhalefallPost.ico build/WhalefallPost.exe
        if ($LASTEXITCODE -ne 0) { throw 'Windows icon, version or embedded data verification failed.' }
    }
} finally { Pop-Location }
