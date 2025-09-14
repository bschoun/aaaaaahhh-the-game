extends Node

signal aaaaaahhh_started # When we start an aaaaaahhh
signal aaaaaahhh_stopped # When we end an aaaaaahhh

# How loud we need to be to trigger an event
var volume_threshold : float = 0.1

# Keeps track of whether we're currently aaaaaahhhing or not
var aaaaaahhhing : bool = false

const MAX_SAMPLES: int = 10
var record_live_index: int
var volume_samples: Array = []

var decibels : float = 0
var linear_volume : float = 0

#func _ready() -> void:
	#record_live_index = AudioServer.get_bus_index('Record')
	#stream = AudioStreamMicrophone.new()
	#autoplay = true
	#bus = "Record"
	#playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE
	
func _process(delta: float) -> void:
	record_live_index = AudioServer.get_bus_index("Record")
	if record_live_index == -1:
		return
	var sample = db_to_linear(AudioServer.get_bus_peak_volume_left_db(record_live_index, 0))
	volume_samples.push_front(sample)
	
	if volume_samples.size() > MAX_SAMPLES:
		volume_samples.pop_back()
	
	# Get the average of the samples
	linear_volume = average_array(volume_samples)
	
	decibels = linear_to_db(linear_volume)
	
	# If the volume is at/above the threshold and not currently aaaaaahhing,
	# start aaaaaahhhing
	if linear_volume >= volume_threshold and !aaaaaahhhing:
		aaaaaahhhing = true
		aaaaaahhh_started.emit()
		
	# Otherwise, if we're aaaaaahhhing and the volume goes below the threshold,
	# stop aaaaaahhhing
	elif linear_volume < volume_threshold and aaaaaahhhing:
		aaaaaahhhing = false
		aaaaaahhh_stopped.emit()
		
	#print('Volume: %s' % sample_avg)
	
func average_array(arr: Array) -> float:
	var avg = 0.0
	for i in range(arr.size()):
		avg += arr[i]
	avg /= arr.size()
	return avg
	
