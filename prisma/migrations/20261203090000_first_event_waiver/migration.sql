BEGIN;
LOCK TABLE "Event" IN SHARE ROW EXCLUSIVE MODE;
-- Keep the claim even after an event is cancelled or permanently removed.
ALTER TABLE "Organization" ADD COLUMN "firstPublishedEventId" UUID;
UPDATE "Organization" o SET "firstPublishedEventId" = first_event.id
FROM (
  SELECT DISTINCT ON ("orgId") "orgId", id FROM "Event"
  WHERE NOT "isTest" AND ("publishedAt" IS NOT NULL OR status IN ('PUBLISHED', 'ENDED', 'SUSPENDED'))
  ORDER BY "orgId", COALESCE("publishedAt", "createdAt"), id
) first_event WHERE o.id = first_event."orgId";

CREATE FUNCTION claim_first_published_event() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  UPDATE "Organization" SET "firstPublishedEventId" = NEW.id
  WHERE id = NEW."orgId" AND "firstPublishedEventId" IS NULL;
  RETURN NEW;
END;
$$;
CREATE TRIGGER claim_first_published_event
AFTER INSERT OR UPDATE OF status, "isTest" ON "Event"
FOR EACH ROW WHEN (NEW.status = 'PUBLISHED' AND NOT NEW."isTest")
EXECUTE FUNCTION claim_first_published_event();
COMMIT;
