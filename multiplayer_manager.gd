extends Node

var peer = ENetMultiplayerPeer.new()
signal user_joined(client_id : int, meta_user_id : int)


func host_multiplayer() -> void:
	peer.create_server(1027)
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(add_player)
	#add_player() # TODO: Maybe bring this back soon
	print("HOSTING MULTIPLAYER")
	
func join_multiplayer(ip_address : String) -> void:
	print("JOINING MULTIPLAYER")
	peer.create_client(ip_address, 1027)
	multiplayer.multiplayer_peer = peer
	
	
@rpc("any_peer")
func receive_message_from_client(sender_id: int, message: String):
	print("Received message from client ", sender_id, ": ", message)
	# Process the message on the server
	# You can then potentially send a response back to the client or other clients

@rpc("any_peer")
func receive_meta_user_id_from_client(sender_id: int, meta_user_id: int):
	print("Client %d has Meta User ID %d" % [sender_id, meta_user_id])
	user_joined.emit(sender_id, meta_user_id)
	
@rpc("any_peer", "call_remote", "reliable")
func receive_message_from_server(message: String):
	print("Received message from server: ", message)
	
	send_message_to_server("Hello world!!!")
	send_meta_user_id_to_server()
	
func send_meta_user_id_to_server():
	var my_id = multiplayer.get_unique_id()
	var meta_user_id : int = MetaPlatformSDK.user_get_logged_in_user_id()
	rpc("receive_meta_user_id_from_client", my_id, meta_user_id)
	
func send_message_to_server(message_text: String):
	# Get the ID of the local peer (client)
	var my_id = multiplayer.get_unique_id()
	
	# Call the RPC function on the server
	rpc("receive_message_from_client", my_id, message_text)
	
func send_message_to_client(client_id: int, message: String):
	# Call the 'receive_message_from_server' function on the specific client
	# The first argument is the peer ID, the second is the function name,
	# and subsequent arguments are passed to the function.
	receive_message_from_server.rpc_id(client_id, message)
	
func _on_meta_platform_platform_initialized(host: bool, host_ip : String) -> void:
	if host:
		host_multiplayer()
	else:
		join_multiplayer(host_ip)

func add_player(id = 1) -> void:
	#user_joined.emit(id, joining_meta_user)
	# Would be nice to show the "echolocation" of joining users
	send_message_to_client(id, "Welcome to the server!")

# TODO: Do I need this?
func del_player(id) -> void:
	rpc("_del_player", id)
	
func exit_game(id) -> void:
	multiplayer.peer_disconnected.connect(del_player)

@rpc("any_peer", "call_local")
func _del_player(id):
	pass
	#get_node(str(id)).queue_free()
