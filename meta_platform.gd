extends Node

signal platform_initialized(host: bool, ip_address: String)

var joining_meta_users : Array[int] = []

var initialized : bool = false
var launch_details : MetaPlatformSDK_LaunchDetails


func _ready() -> void:
	setup_meta_platform_sdk()
	MetaPlatformSDK.notification_received.connect(_on_notification_received)
	
func _on_notification_received(message : MetaPlatformSDK_Message):
	if message.type == MetaPlatformSDK.MessageType.MESSAGE_NOTIFICATION_GROUP_PRESENCE_JOIN_INTENT_RECEIVED:
		joining_meta_users.append(message.get_user().id)
		print("Join intent received")
		print(message.get_user().id)
	elif message.type == MetaPlatformSDK.MessageType.MESSAGE_NOTIFICATION_GROUP_PRESENCE_LEAVE_INTENT_RECEIVED:
		var user_id = message.get_user().id
		var idx = joining_meta_users.find(user_id)
		joining_meta_users.remove_at(idx)
		print("Leave intent received")
	elif message.type == MetaPlatformSDK.MessageType.MESSAGE_NOTIFICATION_GROUP_PRESENCE_INVITATIONS_SENT:
		print(message.data)
		print("Invitations sent")
	else:
		print("A different message received")
		print(message.type)
		print(message.data)
		
	
func get_local_ip() -> String:
	var ip = ""
	for address in IP.get_local_addresses():
		# Filter for IPv4 addresses and exclude loopback/APIPA addresses
		if "." in address and not address.begins_with("127.") and not address.begins_with("169.254."):
			# Prioritize private IP address ranges (e.g., 192.168., 10., 172.16-31.)
			if address.begins_with("192.168.") or address.begins_with("10.") or \
				(address.begins_with("172.") and int(address.split(".")[1]) >= 16 and int(address.split(".")[1]) <= 31):
				ip = address
				break # Found a suitable private IP, exit loop
			elif ip == "": # If no private IP found yet, take the first valid non-private IP
				ip = address
	return ip

func setup_meta_platform_sdk():
	var result: MetaPlatformSDK_Message
	var host : bool = true
	var host_ip: String
	
	# Replace "1234" with your App ID.
	result = await MetaPlatformSDK.initialize_platform_async("24949037718035813").completed
	if result.is_error():
		print("Unable to initialize the platform SDK: ", result.error)
		return

	# Check that the user owns this app and is entitled to use it.
	result = await MetaPlatformSDK.entitlement_get_is_viewer_entitled_async().completed
	if result.is_error():
		print("The user isn't entitled: ", result.error)
		return
	
	# Get the launch details. Was the launch due to an invite?
	launch_details = MetaPlatformSDK.application_lifecycle_get_launch_details()
	
	if launch_details.launch_type == MetaPlatformSDK.LaunchType.LAUNCH_TYPE_NORMAL:
		
		print("Launch type: NORMAL")
		
		# Get your local IP address. We want to have others join us 
		host_ip = get_local_ip()
		print("Your local ip is: %s" % host_ip)
		
		# Set group presence options to allow others to join the game
		var group_presence_options = MetaPlatformSDK_GroupPresenceOptions.new()
		group_presence_options.set_is_joinable(true)
		group_presence_options.set_lobby_session_id(host_ip)
		group_presence_options.set_match_session_id(host_ip)
		
		# This API name is something I set up within the Meta Horizon Developer Dashboard
		group_presence_options.set_destination_api_name("main")
		result = await MetaPlatformSDK.group_presence_set_async(group_presence_options).completed
		if result.is_error():
			print("ERROR")
		elif result.is_success():
			print("SUCCESS")
		print(result.data)
		host = true
		
	elif launch_details.launch_type == MetaPlatformSDK.LaunchType.LAUNCH_TYPE_INVITE or launch_details.launch_type == MetaPlatformSDK.LaunchType.LAUNCH_TYPE_DEEPLINK:
		
		print("Launch type: INVITE")
		
		'''var group_presence_options = MetaPlatformSDK_GroupPresenceOptions.new()
		group_presence_options.set_is_joinable(false)
		group_presence_options.set_lobby_session_id(host_ip)
		group_presence_options.set_match_session_id(host_ip)
		
		# This API name is something I set up within the Meta Horizon Developer Dashboard
		group_presence_options.set_destination_api_name("main")
		
		result = await MetaPlatformSDK.group_presence_set_async(group_presence_options).completed
		if result.is_error():
			print("ERROR")
		elif result.is_success():
			print("SUCCESS")
		print(result.data)'''
		# Get the local IP address of the host
		host_ip = launch_details.lobby_session_id
		host = false
		
	else:
		print("Error, unhandled launch type")



	# Get the list of the user's friends who also own this app.
	# NOTE: This will only work if you requested access to "Friends" on your DUC (see earlier instructions).
	#result = await MetaPlatformSDK.user_get_logged_in_user_friends_async().completed
	#if result.is_error():
	#	print("Unable to get friends: ", result.error)
	#	return

	#print("My friends:")
	#for user in result.data:
	#	print("- ", user)
	platform_initialized.emit(host, host_ip)
	initialized = true
	

func _on_main_focus_lost() -> void:
	print("PLATFORM: FOCUS LOST")


func _on_main_focus_gained() -> void:
	if not initialized:
		return
	print("PLATFORM: FOCUS GAINED")
	var result: MetaPlatformSDK_Message
	result = await MetaPlatformSDK.group_presence_get_sent_invites_async().completed
	print(result.data)
