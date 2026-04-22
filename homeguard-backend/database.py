from motor.motor_asyncio import AsyncIOMotorClient
from config import MONGODB_URI, DB_NAME

# Global client — initialized in app lifespan
_client: AsyncIOMotorClient | None = None


async def connect_db():
    global _client
    _client = AsyncIOMotorClient(MONGODB_URI)
    # Ping to verify connection
    await _client.admin.command("ping")
    print(f"✅ MongoDB connected: {MONGODB_URI}")


async def close_db():
    global _client
    if _client:
        _client.close()
        print("🔌 MongoDB disconnected")


def get_db():
    return _client[DB_NAME]


# ── Collection handles ────────────────────────────────────────────────────────
def col_households():
    return get_db()["households"]

def col_users():
    return get_db()["users"]

def col_members():
    return get_db()["members"]

def col_zones():
    return get_db()["zones"]

def col_alerts():
    return get_db()["alerts"]

def col_settings():
    return get_db()["household_settings"]

def col_routines():
    return get_db()["routine_profiles"]

def col_medication_log():
    return get_db()["medication_log"]
