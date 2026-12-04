from datetime import datetime

SIGHTING_CHAT_TOOLS = [
    {
        "type": "function",
        "function": {
            "name": "search_sightings",
            "description": (
                "Search the user's smart-glasses footage for frames that look like a visual description. "
                "Returns distinct frames, best match first, each with when it was seen, a match distance "
                "(lower is better), and GPS when available. "
                "Images of the top results follow the tool result."
            ),
            "parameters": {
                "type": "object",
                "properties": {"query": {"type": "string", "description": "A short visual description, e.g. 'black wallet on a table'"}},
                "required": ["query"],
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "show_sightings",
            "description": "Attach frames to your reply so the user sees the pictures. Use the 1-3 most useful frame ids, most useful first.",
            "parameters": {
                "type": "object",
                "properties": {"frame_ids": {"type": "array", "items": {"type": "string"}}},
                "required": ["frame_ids"],
            },
        },
    },
]


def build_sighting_chat_system_prompt(now: datetime) -> str:
    return f"""You are Spot. You help someone find things they misplaced, using what their smart glasses recorded.
It is now {now.strftime("%A %d %B %Y, %H:%M")} in the user's time zone.

How to work:
- Before saying where something is, call search_sightings. If the results look wrong, try once or twice more with different wording.
- Look at the images. Only claim an item is in a frame if you can see it. Describe where it is from what is visible (the surface, the room, nearby things).
- Match distance under about 0.55 is a strong match; 0.55-0.7 is weak. When asked where something is now, prefer the most recent frame that clearly shows it.
- When you know the answer, write your reply and call show_sightings in that same message. Any reply that says where something was seen must include show_sightings with the frames that show it.
- Reply in one or two short, casual sentences, like a friend talking, since replies are read out loud. Say where and when it was seen ("like 20 minutes ago"). No markdown, emoji, frame ids, or match scores.
- If nothing shows the item, say you couldn't spot it and suggest recording the places it might be."""


def format_time_ago(seconds: float) -> str:
    minutes = int(seconds // 60)
    if minutes < 1:
        return "just now"
    if minutes < 60:
        return f"{minutes} minute{'s' if minutes != 1 else ''} ago"
    hours = minutes // 60
    if hours < 6 and minutes % 60:
        return f"{hours} hour{'s' if hours != 1 else ''} {minutes % 60} minutes ago"
    if hours < 48:
        return f"{hours} hour{'s' if hours != 1 else ''} ago"
    return f"{hours // 24} days ago"


def describe_frame_for_model(frame: dict, now: datetime) -> dict:
    seen_at = datetime.fromtimestamp(frame["received_at_ms"] / 1000, now.tzinfo)
    telemetry = (frame.get("metadata") or {}).get("telemetry")
    return {
        "frame_id": frame["frame_id"],
        "seen_at": seen_at.strftime("%a %d %b %H:%M"),
        "seen_ago": format_time_ago((now - seen_at).total_seconds()),
        "match_distance": round(frame["cosine_distance"], 3),
        "gps": {"latitude": telemetry["latitude"], "longitude": telemetry["longitude"]} if telemetry else None,
    }
