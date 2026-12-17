"""Read-only peer identity check for the nested Xwayland server."""
from xwayland_identity import verified_nested_xwayland


if __name__ == "__main__":
    display, x_socket, auth, pid = verified_nested_xwayland()
    print(f"PASS Xwayland child pid={pid}; inherited listener={x_socket.name}; display={display}; "
          f"private auth={'present' if auth else 'not required'}")
