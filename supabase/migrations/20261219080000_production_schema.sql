


SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;


CREATE SCHEMA IF NOT EXISTS "public";


ALTER SCHEMA "public" OWNER TO "pg_database_owner";


COMMENT ON SCHEMA "public" IS 'standard public schema';



CREATE TYPE "public"."moderation_status" AS ENUM (
    'pending',
    'approved',
    'rejected'
);


ALTER TYPE "public"."moderation_status" OWNER TO "postgres";


CREATE TYPE "public"."toilet_type" AS ENUM (
    'public',
    'bio'
);


ALTER TYPE "public"."toilet_type" OWNER TO "postgres";


CREATE TYPE "public"."user_role" AS ENUM (
    'user',
    'admin'
);


ALTER TYPE "public"."user_role" OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."handle_new_user"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    AS $$
BEGIN
  INSERT INTO public.profiles (id, email, role)
  VALUES (
    new.id, 
    new.email, 
    'user'::public.user_role
  );
  RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."handle_new_user"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."rls_auto_enable"() RETURNS "event_trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'pg_catalog'
    AS $$
DECLARE
  cmd record;
BEGIN
  FOR cmd IN
    SELECT *
    FROM pg_event_trigger_ddl_commands()
    WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      AND object_type IN ('table','partitioned table')
  LOOP
     IF cmd.schema_name IS NOT NULL AND cmd.schema_name IN ('public') AND cmd.schema_name NOT IN ('pg_catalog','information_schema') AND cmd.schema_name NOT LIKE 'pg_toast%' AND cmd.schema_name NOT LIKE 'pg_temp%' THEN
      BEGIN
        EXECUTE format('alter table if exists %s enable row level security', cmd.object_identity);
        RAISE LOG 'rls_auto_enable: enabled RLS on %', cmd.object_identity;
      EXCEPTION
        WHEN OTHERS THEN
          RAISE LOG 'rls_auto_enable: failed to enable RLS on %', cmd.object_identity;
      END;
     ELSE
        RAISE LOG 'rls_auto_enable: skip % (either system schema or not in enforced list: %.)', cmd.object_identity, cmd.schema_name;
     END IF;
  END LOOP;
END;
$$;


ALTER FUNCTION "public"."rls_auto_enable"() OWNER TO "postgres";

SET default_tablespace = '';

SET default_table_access_method = "heap";


CREATE TABLE IF NOT EXISTS "public"."profiles" (
    "id" "uuid" NOT NULL,
    "updated_at" timestamp with time zone,
    "email" "text",
    "role" "public"."user_role" DEFAULT 'user'::"public"."user_role" NOT NULL
);


ALTER TABLE "public"."profiles" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."toilet_images" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "toilet_id" "uuid" NOT NULL,
    "image_url" "text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "timezone"('utc'::"text", "now"()) NOT NULL
);

ALTER TABLE ONLY "public"."toilet_images" FORCE ROW LEVEL SECURITY;


ALTER TABLE "public"."toilet_images" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."toilet_reports" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "toilet_id" "uuid" NOT NULL,
    "comment" "text",
    "status" "text" DEFAULT 'pending'::"text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "timezone"('utc'::"text", "now"()) NOT NULL,
    "reasons" "text"[] DEFAULT '{}'::"text"[] NOT NULL,
    CONSTRAINT "toilet_reports_status_check" CHECK (("status" = ANY (ARRAY['pending'::"text", 'resolved'::"text", 'dismissed'::"text"])))
);

ALTER TABLE ONLY "public"."toilet_reports" FORCE ROW LEVEL SECURITY;


ALTER TABLE "public"."toilet_reports" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."toilets" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "created_at" timestamp with time zone DEFAULT "timezone"('utc'::"text", "now"()) NOT NULL,
    "type" "public"."toilet_type" NOT NULL,
    "status" "public"."moderation_status" DEFAULT 'pending'::"public"."moderation_status" NOT NULL,
    "latitude" numeric(10,7) NOT NULL,
    "longitude" numeric(10,7) NOT NULL,
    "address" "text",
    "work_hours" "text",
    "price" numeric(6,2) DEFAULT 0.0,
    "stalls_count" integer,
    "urinals_count" integer,
    "has_wheelchair_accessible" boolean DEFAULT false,
    "is_lock_broken" boolean DEFAULT false,
    "has_washbasin" boolean DEFAULT false,
    "moderator_comment" "text",
    "location_hint" "text",
    CONSTRAINT "check_ukraine_bounds" CHECK ((("latitude" >= 44.0) AND ("latitude" <= 52.5) AND (("longitude" >= 22.0) AND ("longitude" <= 40.3))))
);

ALTER TABLE ONLY "public"."toilets" FORCE ROW LEVEL SECURITY;


ALTER TABLE "public"."toilets" OWNER TO "postgres";


ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."toilet_images"
    ADD CONSTRAINT "toilet_images_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."toilet_reports"
    ADD CONSTRAINT "toilet_reports_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."toilets"
    ADD CONSTRAINT "toilets_pkey" PRIMARY KEY ("id");



CREATE INDEX "idx_toilets_approved" ON "public"."toilets" USING "btree" ("status") WHERE ("status" = 'approved'::"public"."moderation_status");



CREATE INDEX "idx_toilets_coordinates" ON "public"."toilets" USING "btree" ("latitude", "longitude");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_id_fkey" FOREIGN KEY ("id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."toilet_images"
    ADD CONSTRAINT "toilet_images_toilet_id_fkey" FOREIGN KEY ("toilet_id") REFERENCES "public"."toilets"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."toilet_reports"
    ADD CONSTRAINT "toilet_reports_toilet_id_fkey" FOREIGN KEY ("toilet_id") REFERENCES "public"."toilets"("id") ON DELETE CASCADE;



CREATE POLICY "Users can view their own profile" ON "public"."profiles" FOR SELECT USING (("auth"."uid"() = "id"));



ALTER TABLE "public"."profiles" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."toilet_images" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "toilet_images_delete_policy" ON "public"."toilet_images" FOR DELETE TO "authenticated" USING (true);



CREATE POLICY "toilet_images_insert_policy" ON "public"."toilet_images" FOR INSERT TO "anon", "authenticated" WITH CHECK ((EXISTS ( SELECT 1
   FROM "public"."toilets"
  WHERE ("toilets"."id" = "toilet_images"."toilet_id"))));



CREATE POLICY "toilet_images_select_policy" ON "public"."toilet_images" FOR SELECT TO "anon", "authenticated" USING (true);



CREATE POLICY "toilet_images_update_policy" ON "public"."toilet_images" FOR UPDATE TO "authenticated" USING (true) WITH CHECK (true);



ALTER TABLE "public"."toilet_reports" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "toilet_reports_delete_policy" ON "public"."toilet_reports" FOR DELETE TO "authenticated" USING (true);



CREATE POLICY "toilet_reports_insert_policy" ON "public"."toilet_reports" FOR INSERT TO "anon", "authenticated" WITH CHECK (("status" = 'pending'::"text"));



CREATE POLICY "toilet_reports_select_policy" ON "public"."toilet_reports" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "toilet_reports_update_policy" ON "public"."toilet_reports" FOR UPDATE TO "authenticated" USING (true) WITH CHECK (true);



ALTER TABLE "public"."toilets" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "toilets_delete_policy" ON "public"."toilets" FOR DELETE TO "authenticated" USING (true);



CREATE POLICY "toilets_insert_policy" ON "public"."toilets" FOR INSERT TO "anon", "authenticated" WITH CHECK ((("auth"."role"() = 'authenticated'::"text") OR (("status" = 'pending'::"public"."moderation_status") AND (("moderator_comment" IS NULL) OR ("moderator_comment" = ''::"text")))));



CREATE POLICY "toilets_select_policy" ON "public"."toilets" FOR SELECT TO "anon", "authenticated" USING (true);



CREATE POLICY "toilets_update_policy" ON "public"."toilets" FOR UPDATE TO "authenticated" USING (true) WITH CHECK (true);



GRANT USAGE ON SCHEMA "public" TO "postgres";
GRANT USAGE ON SCHEMA "public" TO "anon";
GRANT USAGE ON SCHEMA "public" TO "authenticated";
GRANT USAGE ON SCHEMA "public" TO "service_role";



GRANT ALL ON FUNCTION "public"."handle_new_user"() TO "anon";
GRANT ALL ON FUNCTION "public"."handle_new_user"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."handle_new_user"() TO "service_role";



GRANT ALL ON FUNCTION "public"."rls_auto_enable"() TO "anon";
GRANT ALL ON FUNCTION "public"."rls_auto_enable"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."rls_auto_enable"() TO "service_role";



GRANT ALL ON TABLE "public"."profiles" TO "anon";
GRANT ALL ON TABLE "public"."profiles" TO "authenticated";
GRANT ALL ON TABLE "public"."profiles" TO "service_role";



GRANT ALL ON TABLE "public"."toilet_images" TO "anon";
GRANT ALL ON TABLE "public"."toilet_images" TO "authenticated";
GRANT ALL ON TABLE "public"."toilet_images" TO "service_role";



GRANT INSERT,REFERENCES,TRIGGER,MAINTAIN ON TABLE "public"."toilet_reports" TO "anon";
GRANT ALL ON TABLE "public"."toilet_reports" TO "authenticated";
GRANT ALL ON TABLE "public"."toilet_reports" TO "service_role";



GRANT ALL ON TABLE "public"."toilets" TO "anon";
GRANT ALL ON TABLE "public"."toilets" TO "authenticated";
GRANT ALL ON TABLE "public"."toilets" TO "service_role";



ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "service_role";







