extends RefCounted
## 测试中保留播放器和已有的声像母线。采样后只送到进程内新建的静音出口。
const SINK="ReviewSilent"
const MIX="ReviewMix"
const MUSIC="ReviewTheme"
const FOLEY="ReviewFoley"
const BED="ReviewSea"
const CHANNELS=[MIX,MUSIC,FOLEY,BED]
var taps={}
var peaks={}
var largest_jump={}
var peak_at={}
var frames={}
var dropped={}
var tail={}
var summary={}
var windows=0
var title=""
var verify:Callable

func _bus(label:String,parent:String="")->int:
	var index=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(index,label)
	if parent!="":AudioServer.set_bus_send(index,parent)
	return index

func open(callback:Callable):
	verify=callback
	AudioServer.set_bus_mute(_bus(SINK),true)
	for channel in CHANNELS:
		var index=_bus(channel,SINK if channel==MIX else MIX)
		var tap=AudioEffectCapture.new()
		tap.buffer_length=1.
		AudioServer.add_bus_effect(index,tap)
		taps[channel]=tap
		peaks[channel]=0.
		largest_jump[channel]=0.
		peak_at[channel]=""
		frames[channel]=0

func route(app):
	app._music.bus=MUSIC
	app._old_music.bus=MUSIC
	app._bed.bus=BED
	app._solo.bus=FOLEY
	for player in app._voices:
		var index=AudioServer.get_bus_index(player.bus)
		if index>0 and player.bus in app._buses:
			AudioServer.set_bus_send(index,FOLEY)
		else:player.bus=FOLEY

func begin(label:String):
	title=label
	windows+=1
	tail.clear()
	for channel in CHANNELS:
		var tap=taps[channel]
		tap.clear_buffer()
		dropped[channel]=tap.get_discarded_frames()
		summary[channel]={"peak":0.,"step":0.,"frames":0}

func sample():
	for channel in CHANNELS:
		var tap=taps[channel]
		var count=tap.get_frames_available()
		if count==0:continue
		var buf=tap.get_buffer(count)
		if buf.is_empty():continue
		var values=summary[channel]
		var peak=values.peak
		var step=values.step
		var prior:Vector2=tail.get(channel,buf[0])
		for frame in buf:
			peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
			step=maxf(step,maxf(absf(frame.x-prior.x),absf(frame.y-prior.y)))
			prior=frame
		tail[channel]=prior
		values.peak=peak
		values.step=step
		values.frames+=buf.size()

func finish(audible:Array,silent:Array=[]):
	sample()
	for channel in CHANNELS:
		var values=summary[channel]
		var label=title+" "+channel
		var peak=values.peak
		verify.call(taps[channel].get_discarded_frames()==dropped[channel],"dropped audio frames "+label)
		verify.call(peak<.999 and is_finite(peak),"clipped "+label+" peak="+str(peak))
		verify.call(values.step<.85 and is_finite(values.step),"abrupt sample jump "+label+" step="+str(values.step))
		if channel in audible:
			verify.call(values.frames>=1024 and peak>.0003,"silent "+label+" peak="+str(peak))
		if channel in silent:
			verify.call(values.frames>=1024 and peak<.0001,"muted bus leaked "+label+" peak="+str(peak))
		if peak>peaks[channel]:
			peaks[channel]=peak
			peak_at[channel]=title
		largest_jump[channel]=maxf(largest_jump[channel],values.step)
		frames[channel]+=values.frames

func report():
	print("Audio mix ",AudioServer.get_driver_name()," ",AudioServer.get_mix_rate()," Hz, ",windows," captures")
	for channel in CHANNELS:
		print("  ",channel," frames=",frames[channel]," peak=",snappedf(peaks[channel],.0001),
			" max step=",snappedf(largest_jump[channel],.0001)," at ",peak_at[channel])

func close():
	for name in [BED,FOLEY,MUSIC,MIX,SINK]:
		var index=AudioServer.get_bus_index(name)
		if index>0:AudioServer.remove_bus(index)
	taps.clear()
