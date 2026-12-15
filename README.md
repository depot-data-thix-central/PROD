
 
schemaname,tablename,policyname,cmd,roles,qual,with_check
public,activation_codes,Gestion des codes d'activation,ALL,{public},(auth.uid() = user_id),null
public,activation_codes,Les utilisateurs peuvent insérer leur code,ALL,{public},(auth.uid() = user_id),null
public,activity_logs,Insérer ses propres activités,INSERT,{public},null,(auth.uid() = patient_uid)
public,activity_logs,Voir ses propres activités,SELECT,{public},(auth.uid() = patient_uid),null
public,addresses,Les utilisateurs peuvent insérer leurs propres adresses,INSERT,{authenticated},null,(auth.uid() = user_id)
public,addresses,Les utilisateurs peuvent modifier leurs propres adresses,UPDATE,{authenticated},(auth.uid() = user_id),(auth.uid() = user_id)
public,addresses,Les utilisateurs peuvent supprimer leurs propres adresses,DELETE,{authenticated},(auth.uid() = user_id),null
public,addresses,Les utilisateurs peuvent voir leurs propres adresses,SELECT,{authenticated},(auth.uid() = user_id),null
public,admin_certification_actions,admin_actions_read,SELECT,{public},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text))))",null
public,admin_logs,admin_logs_insert,INSERT,{public},null,true
public,admins,admins_read,SELECT,{public},is_admin(),null
public,admins,admins_write,ALL,{public},is_admin(),is_admin()
public,afcon_hero_settings,afcon_hero_admin_insert,INSERT,{authenticated},null,is_hub_admin()
public,afcon_hero_settings,afcon_hero_admin_update,UPDATE,{authenticated},is_hub_admin(),is_hub_admin()
public,afcon_hero_settings,afcon_hero_read,SELECT,{public},true,null
public,afcon_hotel_bookings,bookings_insert,INSERT,{authenticated},null,"((user_id = auth.uid()) AND (EXISTS ( SELECT 1
   FROM afcon_hotels h
  WHERE ((h.id = afcon_hotel_bookings.hotel_id) AND (h.status = 'approved'::text)))))"
public,afcon_hotel_bookings,bookings_select,SELECT,{authenticated},"((user_id = auth.uid()) OR afcon_is_admin() OR (EXISTS ( SELECT 1
   FROM afcon_hotels h
  WHERE ((h.id = afcon_hotel_bookings.hotel_id) AND (h.owner_id = auth.uid())))))",null
public,afcon_hotel_bookings,bookings_update,UPDATE,{authenticated},"((user_id = auth.uid()) OR afcon_is_admin() OR (EXISTS ( SELECT 1
   FROM afcon_hotels h
  WHERE ((h.id = afcon_hotel_bookings.hotel_id) AND (h.owner_id = auth.uid())))))",null
public,afcon_hotel_hero,hero_select,SELECT,{public},true,null
public,afcon_hotel_hero,hero_write,ALL,{authenticated},afcon_is_admin(),afcon_is_admin()
public,afcon_hotel_offers,offers_select,SELECT,{public},"(EXISTS ( SELECT 1
   FROM afcon_hotels h
  WHERE ((h.id = afcon_hotel_offers.hotel_id) AND ((h.owner_id = auth.uid()) OR afcon_is_admin() OR ((h.status = 'approved'::text) AND afcon_hotel_offers.is_active)))))",null
public,afcon_hotel_offers,offers_write,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM afcon_hotels h
  WHERE ((h.id = afcon_hotel_offers.hotel_id) AND ((h.owner_id = auth.uid()) OR afcon_is_admin()))))","(EXISTS ( SELECT 1
   FROM afcon_hotels h
  WHERE ((h.id = afcon_hotel_offers.hotel_id) AND ((h.owner_id = auth.uid()) OR afcon_is_admin()))))"
public,afcon_hotel_rooms,rooms_select,SELECT,{public},"(EXISTS ( SELECT 1
   FROM afcon_hotels h
  WHERE ((h.id = afcon_hotel_rooms.hotel_id) AND ((h.owner_id = auth.uid()) OR afcon_is_admin() OR ((h.status = 'approved'::text) AND afcon_hotel_rooms.is_active)))))",null
public,afcon_hotel_rooms,rooms_write,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM afcon_hotels h
  WHERE ((h.id = afcon_hotel_rooms.hotel_id) AND ((h.owner_id = auth.uid()) OR afcon_is_admin()))))","(EXISTS ( SELECT 1
   FROM afcon_hotels h
  WHERE ((h.id = afcon_hotel_rooms.hotel_id) AND ((h.owner_id = auth.uid()) OR afcon_is_admin()))))"
public,afcon_hotels,hotels_delete,DELETE,{authenticated},((owner_id = auth.uid()) OR afcon_is_admin()),null
public,afcon_hotels,hotels_insert,INSERT,{authenticated},null,(owner_id = auth.uid())
public,afcon_hotels,hotels_select,SELECT,{public},((status = 'approved'::text) OR (owner_id = auth.uid()) OR afcon_is_admin()),null
public,afcon_hotels,hotels_update,UPDATE,{authenticated},((owner_id = auth.uid()) OR afcon_is_admin()),null
public,afcon_restaurant_bookings,rb_insert,INSERT,{authenticated},null,"((user_id = auth.uid()) AND (EXISTS ( SELECT 1
   FROM afcon_restaurants r
  WHERE ((r.id = afcon_restaurant_bookings.restaurant_id) AND (r.status = 'approved'::text)))))"
public,afcon_restaurant_bookings,rb_select,SELECT,{authenticated},"((user_id = auth.uid()) OR afcon_is_admin() OR (EXISTS ( SELECT 1
   FROM afcon_restaurants r
  WHERE ((r.id = afcon_restaurant_bookings.restaurant_id) AND (r.owner_id = auth.uid())))))",null
public,afcon_restaurant_bookings,rb_update,UPDATE,{authenticated},"((user_id = auth.uid()) OR afcon_is_admin() OR (EXISTS ( SELECT 1
   FROM afcon_restaurants r
  WHERE ((r.id = afcon_restaurant_bookings.restaurant_id) AND (r.owner_id = auth.uid())))))",null
public,afcon_restaurant_dishes,dish_select,SELECT,{public},"(EXISTS ( SELECT 1
   FROM afcon_restaurants r
  WHERE ((r.id = afcon_restaurant_dishes.restaurant_id) AND ((r.owner_id = auth.uid()) OR afcon_is_admin() OR ((r.status = 'approved'::text) AND afcon_restaurant_dishes.is_available)))))",null
public,afcon_restaurant_dishes,dish_write,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM afcon_restaurants r
  WHERE ((r.id = afcon_restaurant_dishes.restaurant_id) AND ((r.owner_id = auth.uid()) OR afcon_is_admin()))))","(EXISTS ( SELECT 1
   FROM afcon_restaurants r
  WHERE ((r.id = afcon_restaurant_dishes.restaurant_id) AND ((r.owner_id = auth.uid()) OR afcon_is_admin()))))"
public,afcon_restaurant_hero,rhero_select,SELECT,{public},true,null
public,afcon_restaurant_hero,rhero_write,ALL,{authenticated},afcon_is_admin(),afcon_is_admin()
public,afcon_restaurants,rest_delete,DELETE,{authenticated},((owner_id = auth.uid()) OR afcon_is_admin()),null
public,afcon_restaurants,rest_insert,INSERT,{authenticated},null,(owner_id = auth.uid())
public,afcon_restaurants,rest_select,SELECT,{public},((status = 'approved'::text) OR (owner_id = auth.uid()) OR afcon_is_admin()),null
public,afcon_restaurants,rest_update,UPDATE,{authenticated},((owner_id = auth.uid()) OR afcon_is_admin()),null
public,afcon_rules_sections,rules_delete,DELETE,{authenticated},afcon_rules_is_admin(),null
public,afcon_rules_sections,rules_insert,INSERT,{authenticated},null,afcon_rules_is_admin()
public,afcon_rules_sections,rules_read,SELECT,{public},(is_active OR afcon_rules_is_admin()),null
public,afcon_rules_sections,rules_update,UPDATE,{authenticated},afcon_rules_is_admin(),afcon_rules_is_admin()
public,afcon_shop_orders,shop_orders_insert,INSERT,{authenticated},null,(user_id = auth.uid())
public,afcon_shop_orders,shop_orders_read,SELECT,{authenticated},((user_id = auth.uid()) OR afcon_is_admin()),null
public,afcon_shop_orders,shop_orders_update,UPDATE,{authenticated},afcon_is_admin(),null
public,afcon_shop_products,shop_products_delete,DELETE,{authenticated},afcon_is_admin(),null
public,afcon_shop_products,shop_products_read,SELECT,{public},(is_active OR afcon_is_admin()),null
public,afcon_shop_products,shop_products_update,UPDATE,{authenticated},afcon_is_admin(),afcon_is_admin()
public,afcon_shop_products,shop_products_write,INSERT,{authenticated},null,afcon_is_admin()
public,agencies,agencies_insert_own,INSERT,{authenticated},null,(owner_id = auth.uid())
public,agencies,agencies_select_own,SELECT,{authenticated},(owner_id = auth.uid()),null
public,agencies,agencies_select_public_active,SELECT,"{anon,authenticated}","(status = ANY (ARRAY['active'::text, 'approved'::text]))",null
public,agencies,agencies_update_own,UPDATE,{authenticated},(owner_id = auth.uid()),(owner_id = auth.uid())
public,agencies,owner_insert_agency,INSERT,{public},null,(owner_id = auth.uid())
public,agencies,owner_update_agency,UPDATE,{public},(owner_id = auth.uid()),null
public,agencies,read_active_agencies,SELECT,{public},true,null
public,ai_conversations,Les utilisateurs peuvent insérer leurs propres messages IA,INSERT,{public},null,(auth.uid() = user_id)
public,ai_conversations,Les utilisateurs peuvent supprimer leur historique IA,DELETE,{public},(auth.uid() = user_id),null
public,ai_conversations,Les utilisateurs peuvent voir leurs propres messages IA,SELECT,{public},(auth.uid() = user_id),null
public,ai_conversations,patient own conv,ALL,{public},(auth.uid() = patient_id),(auth.uid() = patient_id)
public,ai_messages,patient own messages,ALL,{public},"(EXISTS ( SELECT 1
   FROM ai_conversations c
  WHERE ((c.id = ai_messages.conversation_id) AND (c.patient_id = auth.uid()))))","(EXISTS ( SELECT 1
   FROM ai_conversations c
  WHERE ((c.id = ai_messages.conversation_id) AND (c.patient_id = auth.uid()))))"
public,app_policies,policies_admin_write,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = ANY (ARRAY['admin'::text, 'superadmin'::text])))))","(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = ANY (ARRAY['admin'::text, 'superadmin'::text])))))"
public,app_policies,policies_public_read,SELECT,{public},true,null
public,app_settings,Admin update app_settings,UPDATE,{authenticated},true,true
public,app_settings,Public read app_settings,SELECT,{public},true,null
public,appointments,patient_full_access,ALL,{public},(auth.uid() = patient_id),(auth.uid() = patient_id)
public,article_likes,allow_authenticated_delete_own_like,DELETE,{public},(auth.uid() = user_id),null
public,article_likes,allow_authenticated_insert_like,INSERT,{public},null,(auth.uid() = user_id)
public,article_likes,allow_public_read_likes,SELECT,{public},true,null
public,article_saves,allow_authenticated_delete_own_save,DELETE,{public},(auth.uid() = user_id),null
public,article_saves,allow_authenticated_insert_save,INSERT,{public},null,(auth.uid() = user_id)
public,article_saves,allow_public_read_saves,SELECT,{public},true,null
public,articles,Création pour tous,INSERT,{public},null,true
public,articles,Lecture pour tous,SELECT,{public},true,null
public,articles,Modification pour tous,UPDATE,{public},true,null
public,articles,Suppression pour tous,DELETE,{public},true,null
public,auctions,Public read auctions,SELECT,{public},true,null
public,audio_space_analytics,Anyone can insert analytics,INSERT,{public},null,(auth.role() = 'authenticated'::text)
public,audio_space_analytics,Host can read own space analytics,SELECT,{public},"(space_id IN ( SELECT audio_spaces.id
   FROM audio_spaces
  WHERE (audio_spaces.host_id = auth.uid())))",null
public,audio_space_messages,audio_space_messages_insert,INSERT,{authenticated},null,"((user_id = auth.uid()) AND (EXISTS ( SELECT 1
   FROM audio_spaces s
  WHERE ((s.id = audio_space_messages.space_id) AND (s.status = 'live'::text)))))"
public,audio_space_messages,audio_space_messages_select,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM audio_spaces s
  WHERE ((s.id = audio_space_messages.space_id) AND (s.status = ANY (ARRAY['live'::text, 'ended'::text])))))",null
public,audio_space_participants,audio_space_participants_insert,INSERT,{authenticated},null,(user_id = auth.uid())
public,audio_space_participants,audio_space_participants_select,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM audio_spaces s
  WHERE ((s.id = audio_space_participants.space_id) AND ((s.status = 'live'::text) OR (s.host_id = auth.uid())))))",null
public,audio_space_participants,audio_space_participants_update,UPDATE,{authenticated},"((user_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM audio_spaces s
  WHERE ((s.id = audio_space_participants.space_id) AND (s.host_id = auth.uid())))))",null
public,audio_spaces,audio_spaces_insert,INSERT,{authenticated},null,(host_id = auth.uid())
public,audio_spaces,audio_spaces_select,SELECT,{authenticated},((status = 'live'::text) OR (host_id = auth.uid()) OR (visibility = 'public'::text)),null
public,audio_spaces,audio_spaces_update,UPDATE,{authenticated},(host_id = auth.uid()),(host_id = auth.uid())
public,audit_events,audit_admin_select,SELECT,{authenticated},is_admin(),null
public,audit_events,audit_insert_own,INSERT,{authenticated},null,((user_id = auth.uid()) OR is_admin())
public,audit_logs,Les utilisateurs peuvent insérer leurs logs,INSERT,{public},null,(auth.uid() = user_id)
public,audit_logs,Les utilisateurs peuvent voir leurs propres logs,SELECT,{public},(auth.uid() = user_id),null
public,authorities,Activer l'insertion pour tous,INSERT,{public},null,true
public,authorities,Allow authenticated delete authorities,DELETE,{public},(auth.role() = 'authenticated'::text),null
public,authorities,Allow authenticated insert authorities,INSERT,{public},null,(auth.role() = 'authenticated'::text)
public,authorities,Allow authenticated update authorities,UPDATE,{public},(auth.role() = 'authenticated'::text),(auth.role() = 'authenticated'::text)
public,authorities,Lecture publique des autorités,SELECT,{public},true,null
public,authority_achievements,Allow admin delete authority_achievements,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,authority_achievements,Allow admin insert authority_achievements,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,authority_achievements,Allow admin update authority_achievements,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,authority_achievements,Allow public read authority_achievements,SELECT,{public},true,null
public,authority_achievements,Insertion achievements,INSERT,{public},null,true
public,authority_career,Allow admin delete authority_career,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,authority_career,Allow admin insert authority_career,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,authority_career,Allow admin update authority_career,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,authority_career,Allow public read authority_career,SELECT,{public},true,null
public,authority_career,Insertion career,INSERT,{public},null,true
public,authority_documents,Allow admin delete authority_documents,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,authority_documents,Allow admin insert authority_documents,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,authority_documents,Allow admin update authority_documents,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,authority_documents,Allow public read authority_documents,SELECT,{public},true,null
public,authority_documents,Insertion documents,INSERT,{public},null,true
public,authority_education,Allow admin delete authority_education,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,authority_education,Allow admin insert authority_education,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,authority_education,Allow admin update authority_education,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,authority_education,Allow public read authority_education,SELECT,{public},true,null
public,authority_education,Insertion education,INSERT,{public},null,true
public,authority_photos,Allow admin delete authority_photos,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,authority_photos,Allow admin insert authority_photos,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,authority_photos,Allow admin update authority_photos,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,authority_photos,Allow public read authority_photos,SELECT,{public},true,null
public,authority_photos,Insertion photos,INSERT,{public},null,true
public,authority_videos,Allow admin delete authority_videos,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,authority_videos,Allow admin insert authority_videos,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,authority_videos,Allow admin update authority_videos,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,authority_videos,Allow public read authority_videos,SELECT,{public},true,null
public,authority_videos,Insertion videos,INSERT,{public},null,true
public,banners,Seuls les admins peuvent ajouter des annonces,INSERT,{public},null,is_admin()
public,banners,Seuls les admins peuvent modifier les annonces,UPDATE,{public},is_admin(),null
public,banners,Seuls les admins peuvent supprimer des annonces,DELETE,{public},is_admin(),null
public,banners,Tout le monde peut voir les annonces,SELECT,{public},(is_active = true),null
public,blocked_users,Bloquer un utilisateur,INSERT,{public},null,(auth.uid() = blocker_id)
public,blocked_users,Débloquer un utilisateur,DELETE,{public},(auth.uid() = blocker_id),null
public,blocked_users,Users can block others,INSERT,{authenticated},null,(auth.uid() = blocker_id)
public,blocked_users,Users can view own blocks,SELECT,{authenticated},(auth.uid() = blocker_id),null
public,blocked_users,Voir ses propres blocages,SELECT,{public},(auth.uid() = blocker_id),null
public,blocked_users,blocked_delete,DELETE,{public},(blocker_id = auth.uid()),null
public,blocked_users,blocked_delete_own,DELETE,{authenticated},(blocker_id = auth.uid()),null
public,blocked_users,blocked_insert,INSERT,{public},null,(blocker_id = auth.uid())
public,blocked_users,blocked_insert_own,INSERT,{authenticated},null,(blocker_id = auth.uid())
public,blocked_users,blocked_select,SELECT,{public},((blocker_id = auth.uid()) OR (blocked_id = auth.uid())),null
public,blocked_users,blocked_select_own,SELECT,{authenticated},((blocker_id = auth.uid()) OR (blocked_id = auth.uid())),null
public,blood_alerts,public_read_alerts,SELECT,{public},(is_active = true),null
public,blood_centres,public_read_centres,SELECT,{public},true,null
public,blood_donations,donor_manage_own,ALL,{public},(auth.uid() = donor_id),(auth.uid() = donor_id)
public,blood_requests,requester_manage_own,ALL,{public},(auth.uid() = requester_id),(auth.uid() = requester_id)
public,book_chapters,Delete chapitres,DELETE,{authenticated},true,null
public,book_chapters,Insertion chapitres,INSERT,{authenticated},null,true
public,book_chapters,Lecture chapitres,SELECT,"{anon,authenticated}",true,null
public,book_chapters,Update chapitres,UPDATE,{authenticated},true,true
public,book_sections,Delete sections,DELETE,{authenticated},true,null
public,book_sections,Insertion sections,INSERT,{authenticated},null,true
public,book_sections,Lecture sections,SELECT,"{anon,authenticated}",true,null
public,book_sections,Update sections,UPDATE,{authenticated},true,true
public,books,books_creator_all,ALL,{public},(auth.uid() = created_by),(auth.uid() = created_by)
public,books,books_insert_admin,INSERT,{authenticated},null,"(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))"
public,books,books_insert_own,INSERT,{authenticated},null,(created_by = auth.uid())
public,books,books_public_read,SELECT,{public},true,null
public,broadcast_receipts,receipts_own_insert,INSERT,{authenticated},null,(user_id = auth.uid())
public,broadcast_receipts,receipts_own_select,SELECT,{authenticated},(user_id = auth.uid()),null
public,broadcast_receipts,receipts_own_update,UPDATE,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,bus_agencies,Agencies viewable by everyone,SELECT,{public},true,null
public,bus_agencies,Owners can update their own agency,UPDATE,{public},(auth.uid() = owner_id),null
public,bus_agencies,Users can create their own agency,INSERT,{public},null,(auth.uid() = owner_id)
public,bus_agencies,allow_admin_read,SELECT,{public},true,null
public,bus_agencies,allow_owner_insert,INSERT,{public},null,(auth.uid() = owner_id)
public,bus_agencies,allow_owner_read,SELECT,{public},(auth.uid() = owner_id),null
public,bus_agencies,bus_agencies_insert_own,INSERT,{authenticated},null,(owner_id = auth.uid())
public,bus_agencies,bus_agencies_select_own,SELECT,{authenticated},(owner_id = auth.uid()),null
public,bus_agencies,bus_agencies_update_own,UPDATE,{authenticated},(owner_id = auth.uid()),(owner_id = auth.uid())
public,bus_bookings,Agencies can update bookings for their trips,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM (bus_trips t
     JOIN bus_agencies a ON ((t.agency_id = a.id)))
  WHERE ((t.id = bus_bookings.trip_id) AND (a.owner_id = auth.uid()))))",null
public,bus_bookings,Agencies can view bookings for their trips,SELECT,{public},"(EXISTS ( SELECT 1
   FROM (bus_trips t
     JOIN bus_agencies a ON ((t.agency_id = a.id)))
  WHERE ((t.id = bus_bookings.trip_id) AND (a.owner_id = auth.uid()))))",null
public,bus_bookings,Users can create their own bookings,INSERT,{public},null,(auth.uid() = user_id)
public,bus_bookings,Users can update their own bookings,UPDATE,{public},(auth.uid() = user_id),null
public,bus_bookings,Users can view their own bookings,SELECT,{public},(auth.uid() = user_id),null
public,bus_bookings,agency_read_its_bookings,SELECT,{public},"(EXISTS ( SELECT 1
   FROM agencies
  WHERE ((agencies.id = bus_bookings.agency_id) AND (agencies.owner_id = auth.uid()))))",null
public,bus_bookings,user_manage_own_bookings,ALL,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,bus_seats,Agencies can update seats of their trips,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM (bus_trips t
     JOIN bus_agencies a ON ((t.agency_id = a.id)))
  WHERE ((t.id = bus_seats.trip_id) AND (a.owner_id = auth.uid()))))",null
public,bus_seats,Seats viewable by everyone,SELECT,{public},true,null
public,bus_seats,auth_update_seats,UPDATE,{public},(auth.role() = 'authenticated'::text),null
public,bus_seats,bus_seats_delete_own,DELETE,{authenticated},"(trip_id IN ( SELECT t.id
   FROM (bus_trips t
     JOIN bus_agencies a ON ((a.id = t.agency_id)))
  WHERE (a.owner_id = auth.uid())))",null
public,bus_seats,bus_seats_insert_own,INSERT,{authenticated},null,"(trip_id IN ( SELECT t.id
   FROM (bus_trips t
     JOIN bus_agencies a ON ((a.id = t.agency_id)))
  WHERE (a.owner_id = auth.uid())))"
public,bus_seats,bus_seats_select,SELECT,"{anon,authenticated}",true,null
public,bus_seats,bus_seats_update_own,UPDATE,{authenticated},"(trip_id IN ( SELECT t.id
   FROM (bus_trips t
     JOIN bus_agencies a ON ((a.id = t.agency_id)))
  WHERE (a.owner_id = auth.uid())))","(trip_id IN ( SELECT t.id
   FROM (bus_trips t
     JOIN bus_agencies a ON ((a.id = t.agency_id)))
  WHERE (a.owner_id = auth.uid())))"
public,bus_seats,read_seats,SELECT,{public},true,null
public,bus_trips,Agencies can create trips,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM bus_agencies
  WHERE ((bus_agencies.id = bus_trips.agency_id) AND (bus_agencies.owner_id = auth.uid()) AND (bus_agencies.status = 'active'::text))))"
public,bus_trips,Agencies can delete their trips,DELETE,{public},"(EXISTS ( SELECT 1
   FROM bus_agencies
  WHERE ((bus_agencies.id = bus_trips.agency_id) AND (bus_agencies.owner_id = auth.uid()))))",null
public,bus_trips,Agencies can update their trips,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM bus_agencies
  WHERE ((bus_agencies.id = bus_trips.agency_id) AND (bus_agencies.owner_id = auth.uid()))))",null
public,bus_trips,Trips viewable by everyone,SELECT,{public},true,null
public,bus_trips,agency_delete_trip,DELETE,{public},"(EXISTS ( SELECT 1
   FROM agencies
  WHERE ((agencies.id = bus_trips.agency_id) AND (agencies.owner_id = auth.uid()))))",null
public,bus_trips,agency_insert_trip,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM agencies
  WHERE ((agencies.id = bus_trips.agency_id) AND (agencies.owner_id = auth.uid()))))"
public,bus_trips,agency_update_trip,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM agencies
  WHERE ((agencies.id = bus_trips.agency_id) AND (agencies.owner_id = auth.uid()))))",null
public,bus_trips,bus_trips_delete_own,DELETE,{authenticated},"(agency_id IN ( SELECT bus_agencies.id
   FROM bus_agencies
  WHERE (bus_agencies.owner_id = auth.uid())))",null
public,bus_trips,bus_trips_delete_owner,DELETE,{authenticated},"(agency_id IN ( SELECT agencies.id
   FROM agencies
  WHERE (agencies.owner_id = auth.uid())))",null
public,bus_trips,bus_trips_insert_own,INSERT,{authenticated},null,"(agency_id IN ( SELECT bus_agencies.id
   FROM bus_agencies
  WHERE (bus_agencies.owner_id = auth.uid())))"
public,bus_trips,bus_trips_insert_owner,INSERT,{authenticated},null,"(agency_id IN ( SELECT agencies.id
   FROM agencies
  WHERE (agencies.owner_id = auth.uid())))"
public,bus_trips,bus_trips_select_public,SELECT,"{anon,authenticated}",true,null
public,bus_trips,bus_trips_update_own,UPDATE,{authenticated},"(agency_id IN ( SELECT bus_agencies.id
   FROM bus_agencies
  WHERE (bus_agencies.owner_id = auth.uid())))","(agency_id IN ( SELECT bus_agencies.id
   FROM bus_agencies
  WHERE (bus_agencies.owner_id = auth.uid())))"
public,bus_trips,bus_trips_update_owner,UPDATE,{authenticated},"(agency_id IN ( SELECT agencies.id
   FROM agencies
  WHERE (agencies.owner_id = auth.uid())))","(agency_id IN ( SELECT agencies.id
   FROM agencies
  WHERE (agencies.owner_id = auth.uid())))"
public,bus_trips,read_scheduled_trips,SELECT,{public},(status = 'scheduled'::text),null
public,business_extras,extras_owner_write,ALL,{public},"(EXISTS ( SELECT 1
   FROM businesses b
  WHERE ((b.id = business_extras.business_id) AND ((b.owner_uid)::text = (auth.uid())::text))))","(EXISTS ( SELECT 1
   FROM businesses b
  WHERE ((b.id = business_extras.business_id) AND ((b.owner_uid)::text = (auth.uid())::text))))"
public,business_extras,extras_read_public_or_owner,SELECT,{public},"(EXISTS ( SELECT 1
   FROM businesses b
  WHERE ((b.id = business_extras.business_id) AND ((b.status = 'published'::text) OR ((b.owner_uid)::text = (auth.uid())::text)))))",null
public,business_sections,sections_read,SELECT,{public},true,null
public,business_sections,sections_write,ALL,{public},"(auth.uid() = ( SELECT businesses.owner_uid
   FROM businesses
  WHERE (businesses.id = business_sections.business_id)))","(auth.uid() = ( SELECT businesses.owner_uid
   FROM businesses
  WHERE (businesses.id = business_sections.business_id)))"
public,business_stats,stats_read,SELECT,{public},"(auth.uid() = ( SELECT businesses.owner_uid
   FROM businesses
  WHERE (businesses.id = business_stats.business_id)))",null
public,business_stats,stats_write,ALL,{public},"(auth.uid() = ( SELECT businesses.owner_uid
   FROM businesses
  WHERE (businesses.id = business_stats.business_id)))","(auth.uid() = ( SELECT businesses.owner_uid
   FROM businesses
  WHERE (businesses.id = business_stats.business_id)))"
public,business_themes,theme_read,SELECT,{public},true,null
public,business_themes,theme_write,ALL,{public},"(auth.uid() = ( SELECT businesses.owner_uid
   FROM businesses
  WHERE (businesses.id = business_themes.business_id)))","(auth.uid() = ( SELECT businesses.owner_uid
   FROM businesses
  WHERE (businesses.id = business_themes.business_id)))"
public,businesses,biz_insert_rpc_only,INSERT,{public},null,false
public,businesses,biz_read_owner,SELECT,{public},(auth.uid() = owner_uid),null
public,businesses,biz_read_public,SELECT,{public},(status = 'published'::text),null
public,businesses,biz_update_owner,UPDATE,{public},(auth.uid() = owner_uid),(auth.uid() = owner_uid)
public,call_invites,Permettre l'insertion des appels,INSERT,{public},null,(auth.uid() = caller_id)
public,call_invites,Permettre la lecture des appels,SELECT,{public},((auth.uid() = caller_id) OR (auth.uid() = callee_id)),null
public,call_invites,Permettre la mise à jour des appels,UPDATE,{public},((auth.uid() = caller_id) OR (auth.uid() = callee_id)),null
public,call_invites,call_invites_insert,INSERT,{public},null,(caller_id = auth.uid())
public,call_invites,call_invites_select,SELECT,{public},((caller_id = auth.uid()) OR (callee_id = auth.uid())),null
public,call_invites,call_invites_update,UPDATE,{public},((caller_id = auth.uid()) OR (callee_id = auth.uid())),null
public,call_reports,insert own,INSERT,{authenticated},null,(reporter_id = auth.uid())
public,cart,Les utilisateurs peuvent insérer dans leur panier,INSERT,{public},null,(user_id = auth.uid())
public,cart,Les utilisateurs peuvent mettre à jour leur panier,UPDATE,{public},(user_id = auth.uid()),null
public,cart,Les utilisateurs peuvent supprimer de leur panier,DELETE,{public},(user_id = auth.uid()),null
public,cart,Les utilisateurs peuvent voir leur panier,SELECT,{public},(user_id = auth.uid()),null
public,cart_items,cart_items_read_own,SELECT,{public},"(EXISTS ( SELECT 1
   FROM carts c
  WHERE ((c.id = cart_items.cart_id) AND (c.user_id = auth.uid()))))",null
public,cart_items,cart_items_write_own,ALL,{public},"(EXISTS ( SELECT 1
   FROM carts c
  WHERE ((c.id = cart_items.cart_id) AND (c.user_id = auth.uid()))))","(EXISTS ( SELECT 1
   FROM carts c
  WHERE ((c.id = cart_items.cart_id) AND (c.user_id = auth.uid()))))"
public,carts,carts_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,carts,carts_read_own,SELECT,{public},(auth.uid() = user_id),null
public,carts,carts_update_own,UPDATE,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,categories,categories_public_read,SELECT,{public},true,null
public,categories,categories_read_public,SELECT,{public},true,null
public,certificates,cert_public_read_by_hash,SELECT,"{anon,authenticated}",true,null
public,certificates,certificates_instructor_read,SELECT,{public},"(EXISTS ( SELECT 1
   FROM formations
  WHERE ((formations.id = certificates.formation_id) AND (formations.instructor_id = auth.uid()))))",null
public,certificates,certificates_user_read,SELECT,{public},(auth.uid() = user_id),null
public,certification_payments,cert_pay_insert_own,INSERT,{public},null,(user_id = auth.uid())
public,certification_payments,cert_pay_select_own,SELECT,{public},(user_id = auth.uid()),null
public,certification_payments,certification_payments_select_own,SELECT,{authenticated},(user_id = auth.uid()),null
public,certification_payments,pending_cert_admin_read,SELECT,{public},"((user_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text)))))",null
public,certification_requests,cert_req_insert_own,INSERT,{public},null,(user_id = auth.uid())
public,certification_requests,cert_req_select_own,SELECT,{public},(user_id = auth.uid()),null
public,certification_requests,cert_req_update_own_cancel,UPDATE,{public},((user_id = auth.uid()) AND (status = 'pending'::text)),(user_id = auth.uid())
public,certification_requests,certification_requests_select_own,SELECT,{authenticated},(user_id = auth.uid()),null
public,certification_subscriptions,cert_sub_select_own,SELECT,{public},(user_id = auth.uid()),null
public,challenge_participants,challenge_participants_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,challenge_participants,challenge_participants_read_public,SELECT,{public},true,null
public,challenge_participations,Enable insert for challenge participations,INSERT,{authenticated},null,(auth.uid() = user_id)
public,challenge_participations,Enable select for challenge participations,SELECT,{authenticated},true,null
public,challenges,challenges_insert_own,INSERT,{public},null,(auth.uid() = creator_id)
public,challenges,challenges_read_public,SELECT,{public},true,null
public,challenges,challenges_update_own,UPDATE,{public},(auth.uid() = creator_id),null
public,chat_call_blocks,call_blocks_delete,DELETE,{authenticated},(blocked_by = auth.uid()),null
public,chat_call_blocks,call_blocks_insert,INSERT,{authenticated},null,(blocked_by = auth.uid())
public,chat_call_blocks,call_blocks_select,SELECT,{authenticated},true,null
public,chat_secure_mode,sm_delete,DELETE,{authenticated},(enabled_by = auth.uid()),null
public,chat_secure_mode,sm_insert,INSERT,{authenticated},null,"((enabled_by = auth.uid()) AND (EXISTS ( SELECT 1
   FROM conversation_participants p
  WHERE ((p.conversation_id = chat_secure_mode.conversation_id) AND (p.user_id = auth.uid())))))"
public,chat_secure_mode,sm_select,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM conversation_participants p
  WHERE ((p.conversation_id = chat_secure_mode.conversation_id) AND (p.user_id = auth.uid()))))",null
public,cities,Allow admin delete cities,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,cities,Allow admin update cities,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,cities,Allow admin write cities,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,cities,Allow public read cities,SELECT,{public},true,null
public,cities,Authenticated write cities,ALL,{authenticated},true,true
public,cities,Autoriser suppression pour cities,DELETE,{public},true,null
public,cities,Autoriser tout pour cities,ALL,{public},true,true
public,cities,Cities are viewable by everyone,SELECT,{public},true,null
public,cities,Public read cities,SELECT,{public},true,null
public,cities,cities_admin_write,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))","(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))"
public,cities,cities_public_read,SELECT,{public},true,null
public,cities,public_read_cities,SELECT,{public},true,null
public,comment_likes,Gestion likes commentaires,ALL,{public},(auth.uid() = user_id),null
public,comment_likes,Lecture likes commentaires,SELECT,{public},true,null
public,comment_likes,comment likes readable by all,SELECT,{public},true,null
public,comment_likes,comment_likes_all,ALL,{public},true,true
public,comment_reports,Autoriser l'insertion de signalements,INSERT,{authenticated},null,true
public,comment_reports,reports insertable by authenticated,INSERT,{public},null,(auth.uid() = reporter_id)
public,comments,comments_delete,DELETE,{public},(user_id = auth.uid()),null
public,comments,comments_delete_own,DELETE,{public},(auth.uid() = user_id),null
public,comments,comments_insert,INSERT,{public},null,(user_id = auth.uid())
public,comments,comments_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,comments,comments_owner,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,comments,comments_read,SELECT,{public},true,null
public,comments,comments_read_public,SELECT,{public},true,null
public,comments,comments_select,SELECT,{public},true,null
public,comments,comments_update,UPDATE,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,comments,comments_update_own,UPDATE,{public},(auth.uid() = user_id),null
public,communities,Authenticated users can create communities,INSERT,{authenticated},null,(auth.uid() = created_by)
public,communities,communities_insert_own,INSERT,{public},null,(auth.uid() = created_by)
public,communities,communities_read_public,SELECT,{public},true,null
public,community_members,community_members_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,community_members,community_members_read_public,SELECT,{public},true,null
public,community_messages,Admin can manage all,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM community_members
  WHERE ((community_members.community_id = community_messages.community_id) AND (community_members.user_id = auth.uid()) AND (community_members.role = ANY (ARRAY['admin'::text, 'owner'::text])))))",null
public,community_messages,Author can manage own messages,ALL,{authenticated},(auth.uid() = user_id),(auth.uid() = user_id)
public,community_messages,Members can read,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM community_members
  WHERE ((community_members.community_id = community_messages.community_id) AND (community_members.user_id = auth.uid()))))",null
public,community_messages,Members can write,INSERT,{authenticated},null,"((auth.uid() = user_id) AND (EXISTS ( SELECT 1
   FROM community_members
  WHERE ((community_members.community_id = community_messages.community_id) AND (community_members.user_id = auth.uid())))))"
public,companies,Admins can manage companies,ALL,{public},"((auth.uid() IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM user_roles
  WHERE ((user_roles.user_id = auth.uid()) AND (user_roles.role = 'admin'::text)))))",null
public,companies,Companies can manage their own,ALL,{public},"((auth.uid() IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM user_roles
  WHERE ((user_roles.user_id = auth.uid()) AND (user_roles.role = 'company'::text) AND (user_roles.company_id = companies.id)))))",null
public,companies,Public can view companies,SELECT,{public},true,null
public,connection_requests,users_can_delete_own_requests,DELETE,{public},((auth.uid() = sender_id) OR (auth.uid() = receiver_id)),null
public,connection_requests,users_can_insert_requests,INSERT,{public},null,(auth.uid() = sender_id)
public,connection_requests,users_can_update_own_requests,UPDATE,{public},((auth.uid() = sender_id) OR (auth.uid() = receiver_id)),null
public,connection_requests,users_can_view_own_requests,SELECT,{public},((auth.uid() = sender_id) OR (auth.uid() = receiver_id)),null
public,connections,users_can_delete_own_connections,DELETE,{public},((auth.uid() = user1_id) OR (auth.uid() = user2_id)),null
public,connections,users_can_insert_connections,INSERT,{public},null,((auth.uid() = user1_id) OR (auth.uid() = user2_id))
public,connections,users_can_view_own_connections,SELECT,{public},((auth.uid() = user1_id) OR (auth.uid() = user2_id)),null
public,contacts_urgence,users can manage own contacts_urgence,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,conversation_participants,Autoriser INSERT participants,INSERT,{public},null,(auth.role() = 'authenticated'::text)
public,conversation_participants,Autoriser SELECT participants,SELECT,{public},(auth.role() = 'authenticated'::text),null
public,conversation_participants,Autoriser UPDATE participants,UPDATE,{public},(auth.role() = 'authenticated'::text),null
public,conversation_participants,Autoriser l'insertion de participants,INSERT,{public},null,(auth.role() = 'authenticated'::text)
public,conversation_participants,Users can view participants of their conversations,SELECT,{public},is_conversation_participant(conversation_id),null
public,conversation_participants,cp_delete,DELETE,{public},(user_id = auth.uid()),null
public,conversation_participants,cp_insert,INSERT,{public},null,((user_id = auth.uid()) OR is_conversation_member(conversation_id))
public,conversation_participants,cp_select,SELECT,{public},((user_id = auth.uid()) OR is_conversation_member(conversation_id)),null
public,conversation_participants,cp_update,UPDATE,{public},((user_id = auth.uid()) OR is_conversation_member(conversation_id)),null
public,conversation_participants,delete_participants,DELETE,{public},"((auth.uid() = user_id) OR is_admin(conversation_id, auth.uid()))",null
public,conversation_participants,insert_participants,INSERT,{public},null,"((auth.uid() = user_id) OR is_admin(conversation_id, auth.uid()))"
public,conversation_participants,update_participants,UPDATE,{public},"is_admin(conversation_id, auth.uid())","is_admin(conversation_id, auth.uid())"
public,conversation_participants,view_participants,SELECT,{public},"is_participant(conversation_id, auth.uid())",null
public,conversations,Agents can update escalated conversation,UPDATE,{public},"((auth.uid() = assigned_agent_id) OR (EXISTS ( SELECT 1
   FROM escalation_steps es
  WHERE ((es.conversation_id = conversations.id) AND (es.to_agent_id = auth.uid()) AND (es.status = 'pending'::text)))))",true
public,conversations,Agents can view assigned or escalated,SELECT,{public},"((auth.uid() = assigned_agent_id) OR (auth.uid() = created_by) OR (EXISTS ( SELECT 1
   FROM escalation_steps es
  WHERE ((es.conversation_id = conversations.id) AND (es.to_agent_id = auth.uid())))))",null
public,conversations,Users can insert conversations,INSERT,{authenticated},null,(created_by = auth.uid())
public,conversations,Users can update their conversations,UPDATE,{public},"is_participant(id, auth.uid())",null
public,conversations,Users can view their conversations,SELECT,{public},"is_participant(id, auth.uid())",null
public,conversations,conv_select,SELECT,{public},is_conversation_member(id),null
public,conversations,conv_update,UPDATE,{public},is_conversation_member(id),null
public,delivery_admins,admins_read_all,SELECT,{public},true,null
public,delivery_offers,Allow all for everyone,ALL,{public},true,true
public,delivery_offers,offers_read_all,SELECT,{public},(is_active = true),null
public,delivery_offers,offers_write_admin,ALL,{public},"(EXISTS ( SELECT 1
   FROM delivery_admins
  WHERE (delivery_admins.user_id = auth.uid())))",null
public,delivery_routes,Allow all for everyone,ALL,{public},true,true
public,delivery_routes,routes_read_all,SELECT,{public},true,null
public,delivery_routes,routes_write_admin,ALL,{public},"(EXISTS ( SELECT 1
   FROM delivery_admins
  WHERE (delivery_admins.user_id = auth.uid())))",null
public,delivery_shipments,Allow all for everyone,ALL,{public},true,true
public,delivery_shipments,shipments_admin_all,ALL,{public},"(EXISTS ( SELECT 1
   FROM delivery_admins
  WHERE (delivery_admins.user_id = auth.uid())))",null
public,delivery_shipments,shipments_insert,INSERT,{public},null,(sender_id = auth.uid())
public,delivery_shipments,shipments_owner,SELECT,{public},(sender_id = auth.uid()),null
public,delivery_tracking,allow_insert_tracking,INSERT,{public},null,true
public,delivery_tracking,allow_read_tracking,SELECT,{public},true,null
public,delivery_tracking,allow_update_tracking,UPDATE,{public},true,null
public,delivery_tracking_events,Allow all for everyone,ALL,{public},true,true
public,delivery_tracking_events,events_read_all,SELECT,{public},true,null
public,delivery_tracking_events,events_write,INSERT,{public},null,true
public,doctors,anyone_can_read_active_doctors,SELECT,{public},(is_active = true),null
public,document_folders,own folders,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,document_reports,rep_select,SELECT,{public},((reporter_id = auth.uid()) OR is_vault_admin()),null
public,document_share_screenshots,screenshots_insert_own,INSERT,{authenticated},null,(captured_by = auth.uid())
public,document_share_screenshots,screenshots_select_sender,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM document_shares s
  WHERE ((s.id = document_share_screenshots.share_id) AND (s.sender_id = auth.uid()))))",null
public,document_shares,document_shares_insert_sender,INSERT,{authenticated},null,(sender_id = auth.uid())
public,document_shares,document_shares_select_own,SELECT,{authenticated},"((sender_id = auth.uid()) OR (recipient_user_id = auth.uid()) OR (recipient_thix_id = ( SELECT profiles.thix_id
   FROM profiles
  WHERE (profiles.id = auth.uid()))))",null
public,document_shares,document_shares_update_parties,UPDATE,{authenticated},"((sender_id = auth.uid()) OR (recipient_user_id = auth.uid()) OR (recipient_thix_id = ( SELECT profiles.thix_id
   FROM profiles
  WHERE (profiles.id = auth.uid()))))",null
public,document_signatures,sig_select_own,SELECT,{public},((signer_id = auth.uid()) OR is_vault_admin()),null
public,document_transactions,own transactions,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,documents,documents_delete_own,DELETE,{authenticated},(user_id = auth.uid()),null
public,documents,documents_insert_own,INSERT,{authenticated},null,(user_id = auth.uid())
public,documents,documents_select_authorized,SELECT,{authenticated},"((user_id = auth.uid()) OR is_admin() OR (EXISTS ( SELECT 1
   FROM profile_access_requests par
  WHERE ((par.requester_id = auth.uid()) AND (par.profile_id = documents.user_id) AND (par.status = 'approved'::text) AND ((par.approved_until IS NULL) OR (par.approved_until > now()))))))",null
public,documents,documents_update_own,UPDATE,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,drc_portal_highlights,ph_read,SELECT,{public},true,null
public,drc_portal_highlights,ph_write,ALL,{authenticated},is_thix_moderator(),is_thix_moderator()
public,drc_portal_media,drc_media_delete_editor,DELETE,{authenticated},is_drc_portal_editor(),null
public,drc_portal_media,drc_media_insert_editor,INSERT,{authenticated},null,is_drc_portal_editor()
public,drc_portal_media,drc_media_select,SELECT,"{anon,authenticated}",((is_active = true) OR is_drc_portal_editor()),null
public,drc_portal_media,drc_media_update_editor,UPDATE,{authenticated},is_drc_portal_editor(),is_drc_portal_editor()
public,drivers,allow_read_drivers,SELECT,{public},true,null
public,emergency_alerts,Users can create own alerts,INSERT,{public},null,(auth.uid() = user_id)
public,emergency_alerts,Users can update own alerts,UPDATE,{public},(auth.uid() = user_id),null
public,emergency_alerts,Users can view own alerts,SELECT,{public},(auth.uid() = user_id),null
public,emergency_contacts,emergency_contacts_delete_own,DELETE,{public},(auth.uid() = user_id),null
public,emergency_contacts,emergency_contacts_read_own,SELECT,{public},(auth.uid() = user_id),null
public,emergency_contacts,emergency_contacts_update_own,UPDATE,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,emergency_contacts,emergency_contacts_write_own,INSERT,{public},null,(auth.uid() = user_id)
public,emergency_contacts_notified,Users can manage own contacts,ALL,{public},"(EXISTS ( SELECT 1
   FROM emergency_alerts
  WHERE ((emergency_alerts.id = emergency_contacts_notified.alert_id) AND (emergency_alerts.user_id = auth.uid()))))",null
public,emergency_locations,Users can insert locations for own alerts,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM emergency_alerts
  WHERE ((emergency_alerts.id = emergency_locations.alert_id) AND (emergency_alerts.user_id = auth.uid()))))"
public,emergency_locations,Users can view own locations,SELECT,{public},"(EXISTS ( SELECT 1
   FROM emergency_alerts
  WHERE ((emergency_alerts.id = emergency_locations.alert_id) AND (emergency_alerts.user_id = auth.uid()))))",null
public,emergency_photos,Users can insert own photos,INSERT,{public},null,(auth.uid() = user_id)
public,emergency_photos,Users can view own photos,SELECT,{public},(auth.uid() = user_id),null
public,enrollments,enrollments_delete_own,DELETE,{authenticated},(uid = auth.uid()),null
public,enrollments,enrollments_insert_own,INSERT,{authenticated},null,(uid = auth.uid())
public,enrollments,enrollments_instructor_read,SELECT,{public},"(EXISTS ( SELECT 1
   FROM formations
  WHERE ((formations.id = enrollments.formation_id) AND (formations.instructor_id = auth.uid()))))",null
public,enrollments,enrollments_select_all,SELECT,"{anon,authenticated}",true,null
public,enrollments,enrollments_update_own,UPDATE,{authenticated},(uid = auth.uid()),(uid = auth.uid())
public,enrollments,enrollments_user_all,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,escalation_steps,enable_all_for_authenticated_users,ALL,{public},(auth.role() = 'authenticated'::text),(auth.role() = 'authenticated'::text)
public,escalation_steps,users_can_see_own_escalations,SELECT,{public},(auth.uid() = to_agent_id),null
public,evaluations,eval_delete,DELETE,{authenticated},true,null
public,evaluations,eval_insert,INSERT,{authenticated},null,true
public,evaluations,eval_select,SELECT,{authenticated},true,null
public,evaluations,eval_update,UPDATE,{authenticated},true,true
public,evaluations,evaluations_instructor_all,ALL,{public},"(EXISTS ( SELECT 1
   FROM ((lessons
     JOIN modules ON ((modules.id = lessons.module_id)))
     JOIN formations ON ((formations.id = modules.formation_id)))
  WHERE ((lessons.id = evaluations.lesson_id) AND (formations.instructor_id = auth.uid()))))","(EXISTS ( SELECT 1
   FROM ((lessons
     JOIN modules ON ((modules.id = lessons.module_id)))
     JOIN formations ON ((formations.id = modules.formation_id)))
  WHERE ((lessons.id = evaluations.lesson_id) AND (formations.instructor_id = auth.uid()))))"
public,evaluations,evaluations_public_read,SELECT,{public},true,null
public,event_booking_attempts,Les modérateurs peuvent voir les tentatives,ALL,{public},"((auth.uid() IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM users
  WHERE ((users.id = auth.uid()) AND (users.role = ANY (ARRAY['moderator'::text, 'admin'::text]))))))",null
public,event_booking_limits,Les modérateurs peuvent modifier,ALL,{public},"((auth.uid() IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM users
  WHERE ((users.id = auth.uid()) AND (users.role = ANY (ARRAY['moderator'::text, 'admin'::text]))))))",null
public,event_booking_limits,Tout le monde peut voir les limites,SELECT,{public},true,null
public,event_bookings,Autoriser creation billet,INSERT,{authenticated},null,(auth.uid() = user_id)
public,event_bookings,Autoriser lecture de ses billets,SELECT,{authenticated},(auth.uid() = user_id),null
public,event_bookings,Les modérateurs peuvent tout voir,ALL,{public},"((auth.uid() IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM users
  WHERE ((users.id = auth.uid()) AND (users.role = ANY (ARRAY['moderator'::text, 'admin'::text]))))))",null
public,event_bookings,Les utilisateurs peuvent lire leurs propres billets,SELECT,{public},(auth.uid() = user_id),null
public,event_bookings,Les utilisateurs peuvent voir leurs propres réservations,SELECT,{public},(auth.uid() = user_id),null
public,event_bookings,Permettre la mise à jour du PIN,UPDATE,{public},(auth.uid() = user_id),null
public,event_favorites,Les utilisateurs peuvent gérer leurs favoris,ALL,{public},(auth.uid() = user_id),null
public,event_seats,Autoriser l'insertion pour les utilisateurs authentifiés,INSERT,{authenticated},null,true
public,event_seats,Autoriser la mise à jour pour les utilisateurs authentifiés,UPDATE,{authenticated},true,null
public,event_seats,Autoriser la suppression pour les utilisateurs authentifiés,DELETE,{authenticated},true,null
public,event_seats,Les modérateurs peuvent tout modifier,ALL,{public},"((auth.uid() IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM users
  WHERE ((users.id = auth.uid()) AND (users.role = ANY (ARRAY['moderator'::text, 'admin'::text]))))))",null
public,event_seats,Tout le monde peut voir les places disponibles,SELECT,{public},true,null
public,event_waiting_queue,Autoriser l'insertion dans event_waiting_queue,INSERT,{authenticated},null,true
public,event_waiting_queue,Autoriser la lecture de event_waiting_queue,SELECT,{authenticated},true,null
public,event_waiting_queue,Autoriser la mise a jour de event_waiting_queue,UPDATE,{authenticated},true,null
public,event_waiting_queue,Autoriser la suppression de event_waiting_queue,DELETE,{authenticated},true,null
public,event_waiting_queue,Les modérateurs peuvent tout voir,ALL,{public},"((auth.uid() IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM users
  WHERE ((users.id = auth.uid()) AND (users.role = ANY (ARRAY['moderator'::text, 'admin'::text]))))))",null
public,event_waiting_queue,Les utilisateurs peuvent voir leur position,SELECT,{public},(auth.uid() = user_id),null
public,events,Autoriser creation evenements,INSERT,{authenticated},null,true
public,events,Autoriser modification evenements,UPDATE,{authenticated},true,null
public,events,Autoriser suppression evenements,DELETE,{authenticated},true,null
public,events,Les modérateurs et admins peuvent tout voir,ALL,{public},"((auth.uid() IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM users
  WHERE ((users.id = auth.uid()) AND (users.role = ANY (ARRAY['moderator'::text, 'admin'::text]))))))",null
public,events,Les organisateurs peuvent modifier leurs événements,UPDATE,{public},(auth.uid() = organizer_id),null
public,events,Tout le monde peut voir les événements publics,SELECT,{public},(status <> 'draft'::text),null
public,exchange_rates,Allow public read,SELECT,{public},true,null
public,exchange_rates,Allow service role insert/update,ALL,{public},(auth.role() = 'service_role'::text),null
public,exchange_rates,exchange_rates_read,SELECT,"{anon,authenticated}",true,null
public,exemplary_citizens,Autoriser lecture citoyens,SELECT,{public},true,null
public,exemplary_citizens,citizens_admin_delete,DELETE,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))",null
public,exemplary_citizens,citizens_admin_insert,INSERT,{authenticated},null,"(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))"
public,exemplary_citizens,citizens_admin_update,UPDATE,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))",null
public,exemplary_citizens,citizens_public_read,SELECT,{public},"(COALESCE(is_active, true) = true)",null
public,experiences,users can manage own experiences,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,family_members,family read own,ALL,{public},(auth.uid() = tuteur_id),(auth.uid() = tuteur_id)
public,fan_challenge_participations,chal_part_rw,ALL,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,fan_challenge_participations,chal_part_select,SELECT,{public},((user_id = auth.uid()) OR is_admin()),null
public,fan_challenge_participations,fan_challenge_participations_own,ALL,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,fan_challenges,fan_challenges_admin,ALL,{authenticated},fan_is_admin(),fan_is_admin()
public,fan_challenges,fan_challenges_read,SELECT,"{anon,authenticated}",true,null
public,fan_challenges,fan_challenges_select,SELECT,{public},(((status)::text <> 'draft'::text) OR is_admin()),null
public,fan_challenges,fan_challenges_write,ALL,{public},is_admin(),is_admin()
public,fan_event_registrations,evt_reg_rw,ALL,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,fan_event_registrations,evt_reg_select,SELECT,{public},((user_id = auth.uid()) OR is_admin()),null
public,fan_event_registrations,fan_event_registrations_own,ALL,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,fan_events,fan_events_admin,ALL,{authenticated},fan_is_admin(),fan_is_admin()
public,fan_events,fan_events_read,SELECT,"{anon,authenticated}",true,null
public,fan_events,fan_events_select,SELECT,{public},((is_active = true) OR is_admin()),null
public,fan_events,fan_events_write,ALL,{public},is_admin(),is_admin()
public,fan_highlights,fan_highlights_admin,ALL,{authenticated},fan_is_admin(),fan_is_admin()
public,fan_highlights,fan_highlights_read,SELECT,"{anon,authenticated}",true,null
public,fan_leaderboard,lb_select,SELECT,{public},true,null
public,fan_leaderboard,lb_write,ALL,{public},is_admin(),is_admin()
public,fan_poll_options,fan_poll_options_admin,ALL,{authenticated},fan_is_admin(),fan_is_admin()
public,fan_poll_options,fan_poll_options_read,SELECT,"{anon,authenticated}",true,null
public,fan_poll_options,poll_options_rw,ALL,{public},is_admin(),is_admin()
public,fan_poll_options,poll_options_select,SELECT,{public},true,null
public,fan_poll_votes,fan_poll_votes_own,ALL,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,fan_poll_votes,poll_votes_rw,ALL,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,fan_poll_votes,poll_votes_select,SELECT,{public},((user_id = auth.uid()) OR is_admin()),null
public,fan_polls,fan_polls_admin,ALL,{authenticated},fan_is_admin(),fan_is_admin()
public,fan_polls,fan_polls_read,SELECT,"{anon,authenticated}",true,null
public,fan_polls,fan_polls_select,SELECT,{public},((is_active = true) OR is_admin()),null
public,fan_polls,fan_polls_write,ALL,{public},is_admin(),is_admin()
public,fan_post_comments,Créer un commentaire,INSERT,{public},null,(auth.uid() = author_id)
public,fan_post_comments,Lire commentaires,SELECT,{public},(is_moderated = false),null
public,fan_post_comments,comments_delete,DELETE,{public},((author_id = auth.uid()) OR is_admin()),null
public,fan_post_comments,comments_insert,INSERT,{public},null,(author_id = auth.uid())
public,fan_post_comments,comments_select,SELECT,{public},((is_moderated = false) OR is_admin()),null
public,fan_post_comments,comments_update,UPDATE,{public},((author_id = auth.uid()) OR is_admin()),((author_id = auth.uid()) OR is_admin())
public,fan_post_comments,fan_cmt_delete,DELETE,{authenticated},((author_id = auth.uid()) OR fan_is_admin()),null
public,fan_post_comments,fan_cmt_insert,INSERT,{authenticated},null,(author_id = auth.uid())
public,fan_post_comments,fan_cmt_read,SELECT,"{anon,authenticated}",((is_moderated = false) OR (author_id = auth.uid()) OR fan_is_admin()),null
public,fan_post_likes,Liker un post,INSERT,{public},null,(auth.uid() = user_id)
public,fan_post_likes,Unliker un post,DELETE,{public},(auth.uid() = user_id),null
public,fan_post_likes,fan_post_likes_own,ALL,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,fan_post_likes,likes_select,SELECT,{public},true,null
public,fan_post_likes,likes_write,ALL,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,fan_posts,Créer un post,INSERT,{public},null,(auth.uid() = author_id)
public,fan_posts,Posts publics lisibles,SELECT,{public},((is_visible = true) AND (is_moderated = false)),null
public,fan_posts,Supprimer son post,DELETE,{public},"((author_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM admins
  WHERE ((admins.id)::text = (auth.uid())::text))))",null
public,fan_posts,fan_posts_delete,DELETE,{authenticated},((author_id = auth.uid()) OR fan_is_admin()),null
public,fan_posts,fan_posts_insert,INSERT,{authenticated},null,((author_id = auth.uid()) AND ((is_official = false) OR fan_is_admin()))
public,fan_posts,fan_posts_read,SELECT,"{anon,authenticated}",(((is_visible = true) AND (is_moderated = false)) OR (author_id = auth.uid()) OR fan_is_admin()),null
public,fan_posts,fan_posts_update,UPDATE,{authenticated},fan_is_admin(),fan_is_admin()
public,fan_posts,posts_delete,DELETE,{public},((author_id = auth.uid()) OR is_admin()),null
public,fan_posts,posts_insert,INSERT,{public},null,"((author_id = auth.uid()) AND (( SELECT count(*) AS count
   FROM fan_posts fp
  WHERE ((fp.author_id = auth.uid()) AND (fp.created_at > (now() - '24:00:00'::interval)))) < 50))"
public,fan_posts,posts_select,SELECT,{public},(((is_visible = true) AND (is_moderated = false)) OR is_admin()),null
public,fan_posts,posts_update,UPDATE,{public},((author_id = auth.uid()) OR is_admin()),((author_id = auth.uid()) OR is_admin())
public,fan_prediction_options,fan_prediction_options_admin,ALL,{authenticated},fan_is_admin(),fan_is_admin()
public,fan_prediction_options,fan_prediction_options_read,SELECT,"{anon,authenticated}",true,null
public,fan_prediction_options,pred_options_rw,ALL,{public},is_admin(),is_admin()
public,fan_prediction_options,pred_options_select,SELECT,{public},true,null
public,fan_prediction_votes,fan_prediction_votes_own,ALL,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,fan_prediction_votes,pred_votes_rw,ALL,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,fan_prediction_votes,pred_votes_select,SELECT,{public},((user_id = auth.uid()) OR is_admin()),null
public,fan_predictions,fan_predictions_admin,ALL,{authenticated},fan_is_admin(),fan_is_admin()
public,fan_predictions,fan_predictions_read,SELECT,"{anon,authenticated}",true,null
public,fan_predictions,fan_predictions_select,SELECT,{public},((is_active = true) OR is_admin()),null
public,fan_predictions,fan_predictions_write,ALL,{public},is_admin(),is_admin()
public,fan_profiles,fan_profiles_read,SELECT,"{anon,authenticated}",true,null
public,fan_stories,fan_stories_delete,DELETE,{authenticated},((user_id = auth.uid()) OR fan_is_admin()),null
public,fan_stories,fan_stories_insert,INSERT,{authenticated},null,(user_id = auth.uid())
public,fan_stories,fan_stories_read,SELECT,"{anon,authenticated}",(expires_at > now()),null
public,fan_stories,stories_select,SELECT,{public},true,null
public,fan_stories,stories_write,ALL,{public},is_admin(),is_admin()
public,fan_zone_hero,fan_hero_admin,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (lower(TRIM(BOTH FROM COALESCE(p.role, p.account_type, ''::text))) = ANY (ARRAY['admin'::text, 'supervisor'::text])))))","(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (lower(TRIM(BOTH FROM COALESCE(p.role, p.account_type, ''::text))) = ANY (ARRAY['admin'::text, 'supervisor'::text])))))"
public,fan_zone_hero,fan_hero_read,SELECT,{public},true,null
public,fan_zone_members,fan_zone_members_own,ALL,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,fan_zones,fan_zones_admin,ALL,{authenticated},fan_is_admin(),fan_is_admin()
public,fan_zones,fan_zones_read,SELECT,"{anon,authenticated}",true,null
public,fan_zones,zones_select,SELECT,{public},true,null
public,fan_zones,zones_write,ALL,{public},is_admin(),is_admin()
public,favorites,favorites_delete_own,DELETE,{public},(auth.uid() = user_id),null
public,favorites,favorites_read_own,SELECT,{public},(auth.uid() = user_id),null
public,favorites,favorites_write_own,INSERT,{public},null,(auth.uid() = user_id)
public,fcm_push_queue,Enable all actions for service role,ALL,{service_role},true,true
public,follows,Enable read access for all users,SELECT,{public},true,null
public,follows,L'utilisateur peut follow,INSERT,{public},null,(auth.uid() = follower_id)
public,follows,L'utilisateur peut unfollow,DELETE,{public},(auth.uid() = follower_id),null
public,follows,Lecture publique des abonnements,SELECT,{public},true,null
public,follows,Les utilisateurs peuvent s'abonner,INSERT,{public},null,(auth.uid() = follower_id)
public,follows,Les utilisateurs peuvent se désabonner,DELETE,{public},(auth.uid() = follower_id),null
public,follows,Tout le monde peut voir les abonnements,SELECT,{public},true,null
public,follows,follows_all,ALL,{public},true,true
public,follows,follows_delete,DELETE,{public},(follower_id = auth.uid()),null
public,follows,follows_delete_own,DELETE,{authenticated},(auth.uid() = follower_id),null
public,follows,follows_insert,INSERT,{public},null,((follower_id = auth.uid()) AND (following_id <> auth.uid()))
public,follows,follows_insert_own,INSERT,{authenticated},null,(auth.uid() = follower_id)
public,follows,follows_select,SELECT,{public},true,null
public,follows,follows_select_all,SELECT,{public},true,null
public,formations,formations_instructor_all,ALL,{public},(auth.uid() = instructor_id),(auth.uid() = instructor_id)
public,formations,formations_public_read,SELECT,{public},true,null
public,formations,users can manage own formations,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,forum_replies,forum_replies_public_read,SELECT,{public},true,null
public,forum_replies,forum_replies_user_insert,INSERT,{public},null,(auth.uid() = user_id)
public,forum_replies,forum_replies_user_update_own,UPDATE,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,forum_topics,forum_topics_instructor_update,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM formations
  WHERE ((formations.id = forum_topics.formation_id) AND (formations.instructor_id = auth.uid()))))",null
public,forum_topics,forum_topics_public_read,SELECT,{public},true,null
public,forum_topics,forum_topics_user_insert,INSERT,{public},null,(auth.uid() = user_id)
public,forum_topics,forum_topics_user_update_own,UPDATE,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,group_audit_log,audit_select,SELECT,{authenticated},is_group_admin(group_id),null
public,group_info,Users can delete group info,DELETE,{public},"is_admin(group_id, auth.uid())",null
public,group_info,Users can insert group info,INSERT,{public},null,"is_admin(group_id, auth.uid())"
public,group_info,Users can update group info,UPDATE,{public},"is_admin(group_id, auth.uid())",null
public,group_info,Users can view group info,SELECT,{public},"is_participant(group_id, auth.uid())",null
public,group_info,group_info_delete,DELETE,{authenticated},"(group_role_of(group_id, auth.uid()) = 'owner'::text)",null
public,group_info,group_info_insert,INSERT,{authenticated},null,(created_by = auth.uid())
public,group_info,group_info_select,SELECT,{authenticated},(is_group_member(group_id) OR (is_public = true)),null
public,group_info,group_info_update,UPDATE,{authenticated},"(is_group_admin(group_id) OR (group_role_of(group_id, auth.uid()) = 'editor'::text))",null
public,hashtag_follows,hashtag_own,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,health_alerts,Doctors manage alerts,ALL,{public},((doctor_id)::text = (auth.uid())::text),null
public,health_alerts,Patients read own alerts,SELECT,{public},((patient_id)::text = (auth.uid())::text),null
public,health_appointments,Doctors see own appointments,ALL,{public},((doctor_id)::text = (auth.uid())::text),null
public,health_appointments,Patients see own appointments,ALL,{public},((patient_id)::text = (auth.uid())::text),null
public,health_articles,Public read articles,SELECT,{public},true,null
public,health_consents,Patients manage own consents,ALL,{public},((patient_id)::text = (auth.uid())::text),null
public,health_doctor_slots,Doctors manage own slots,ALL,{public},((doctor_id)::text = (auth.uid())::text),null
public,health_exams,Doctors manage exams,ALL,{public},"(EXISTS ( SELECT 1
   FROM health_appointments
  WHERE ((health_appointments.patient_id = health_exams.patient_id) AND ((health_appointments.doctor_id)::text = (auth.uid())::text))))",null
public,health_exams,Patients see own exams,SELECT,{public},((patient_id)::text = (auth.uid())::text),null
public,health_hospitals,Public read hospitals,SELECT,{public},true,null
public,health_insurance_offers,Public read insurance offers,SELECT,{public},true,null
public,health_links,doctor_read_links,SELECT,{public},"(EXISTS ( SELECT 1
   FROM doctors d
  WHERE ((d.id = health_links.doctor_id) AND (d.user_id = auth.uid()))))",null
public,health_links,owner links,ALL,{public},"((COALESCE(patient_id, patient_uid) = auth.uid()) OR (COALESCE(professional_id, professional_uid) = auth.uid()))","((COALESCE(patient_id, patient_uid) = auth.uid()) OR (COALESCE(professional_id, professional_uid) = auth.uid()))"
public,health_links,patient_manage_links,ALL,{public},(auth.uid() = patient_id),(auth.uid() = patient_id)
public,health_medication_reminders,Patients manage own reminders,ALL,{public},"(EXISTS ( SELECT 1
   FROM health_medications
  WHERE ((health_medications.id = health_medication_reminders.medication_id) AND ((health_medications.patient_id)::text = (auth.uid())::text))))",null
public,health_medications,Patients manage own medications,ALL,{public},((patient_id)::text = (auth.uid())::text),null
public,health_messages,Users see own messages,ALL,{public},(((sender_id)::text = (auth.uid())::text) OR ((recipient_id)::text = (auth.uid())::text)),null
public,health_order_items,Access via order,ALL,{public},"(EXISTS ( SELECT 1
   FROM health_pharmacy_orders
  WHERE ((health_pharmacy_orders.id = health_order_items.order_id) AND (((health_pharmacy_orders.pharmacy_id)::text = (auth.uid())::text) OR ((health_pharmacy_orders.patient_id)::text = (auth.uid())::text)))))",null
public,health_pharmacies,Pharmacy managers manage,ALL,{public},((id)::text = (auth.uid())::text),null
public,health_pharmacies,Public read pharmacies,SELECT,{public},true,null
public,health_pharmacy_inventory_items,Pharmacy managers manage inventory,ALL,{public},((pharmacy_id)::text = (auth.uid())::text),null
public,health_pharmacy_orders,Patients see own orders,SELECT,{public},((patient_id)::text = (auth.uid())::text),null
public,health_pharmacy_orders,Pharmacy managers manage orders,ALL,{public},((pharmacy_id)::text = (auth.uid())::text),null
public,health_prescriptions,Doctors insert prescriptions,INSERT,{public},null,((doctor_id)::text = (auth.uid())::text)
public,health_prescriptions,Doctors see own prescriptions,SELECT,{public},((doctor_id)::text = (auth.uid())::text),null
public,health_prescriptions,Patients see own prescriptions,SELECT,{public},((patient_id)::text = (auth.uid())::text),null
public,health_records,patient and linked pro can all,ALL,{public},"((COALESCE(patient_uid, patient_id) = auth.uid()) OR is_linked_to_patient(COALESCE(patient_uid, patient_id)))","((COALESCE(patient_uid, patient_id) = auth.uid()) OR is_linked_to_patient(COALESCE(patient_uid, patient_id)))"
public,health_records,records owner,ALL,{public},(auth.uid() = patient_id),(auth.uid() = patient_id)
public,health_shares,Patients manage own shares,ALL,{public},((patient_id)::text = (auth.uid())::text),null
public,health_symptoms,Patients manage own symptoms,ALL,{public},((patient_id)::text = (auth.uid())::text),null
public,health_teleexpertise_requests,Doctors manage teleexpertise,ALL,{public},((doctor_id)::text = (auth.uid())::text),null
public,health_teleexpertise_requests,Patients create teleexpertise,INSERT,{public},null,((patient_id)::text = (auth.uid())::text)
public,health_teleexpertise_requests,Patients see own teleexpertise,SELECT,{public},((patient_id)::text = (auth.uid())::text),null
public,health_vaccines,Patients manage own vaccines,ALL,{public},((patient_id)::text = (auth.uid())::text),null
public,health_vitals,Patients manage own vitals,ALL,{public},((patient_id)::text = (auth.uid())::text),null
public,health_wellness_programs,Patients manage own wellness programs,ALL,{public},((patient_id)::text = (auth.uid())::text),null
public,hidden_posts,Hidden posts are private,SELECT,{public},(auth.uid() = user_id),null
public,hidden_posts,Users can delete own hidden posts,DELETE,{public},(auth.uid() = user_id),null
public,hidden_posts,Users can insert own hidden posts,INSERT,{public},null,(auth.uid() = user_id)
public,historical_figures,historical_figures_admin_delete,DELETE,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))",null
public,historical_figures,historical_figures_admin_insert,INSERT,{authenticated},null,"(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))"
public,historical_figures,historical_figures_admin_update,UPDATE,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))",null
public,historical_figures,historical_figures_public_read,SELECT,{public},"(COALESCE(is_active, true) = true)",null
public,home_hub_settings,hub_settings_admin_insert,INSERT,{authenticated},null,is_hub_admin()
public,home_hub_settings,hub_settings_admin_update,UPDATE,{authenticated},is_hub_admin(),is_hub_admin()
public,home_hub_settings,hub_settings_read,SELECT,{public},true,null
public,lessons,lessons_instructor_all,ALL,{public},"(EXISTS ( SELECT 1
   FROM (modules
     JOIN formations ON ((formations.id = modules.formation_id)))
  WHERE ((modules.id = lessons.module_id) AND (formations.instructor_id = auth.uid()))))","(EXISTS ( SELECT 1
   FROM (modules
     JOIN formations ON ((formations.id = modules.formation_id)))
  WHERE ((modules.id = lessons.module_id) AND (formations.instructor_id = auth.uid()))))"
public,lessons,lessons_public_read,SELECT,{public},true,null
public,likes,likes_all,ALL,{public},true,true
public,likes,likes_delete,DELETE,{public},(user_id = auth.uid()),null
public,likes,likes_insert,INSERT,{public},null,(user_id = auth.uid())
public,likes,likes_select,SELECT,{public},true,null
public,live_messages,Auth can send messages,INSERT,{public},null,(auth.uid() = user_id)
public,live_messages,Public read messages,SELECT,{public},true,null
public,live_messages,live_messages_insert,INSERT,{authenticated},null,"((user_id = auth.uid()) AND (char_length(text) <= 200) AND (char_length(text) > 0) AND (username IS NOT NULL) AND (char_length(username) <= 30) AND check_live_chat_rate_limit(auth.uid(), live_id))"
public,live_messages,live_messages_insert_auth,INSERT,{public},null,(auth.uid() = user_id)
public,live_messages,live_messages_no_delete,DELETE,{authenticated},false,null
public,live_messages,live_messages_no_update,UPDATE,{authenticated},false,null
public,live_messages,live_messages_select,SELECT,{authenticated},true,null
public,live_pinned_products,Anyone sees pinned,SELECT,{public},true,null
public,live_pinned_products,Shop owner manages pinned,ALL,{public},"(EXISTS ( SELECT 1
   FROM live_sessions ls
  WHERE ((ls.id = live_pinned_products.session_id) AND (ls.shop_id = auth.uid()))))","(EXISTS ( SELECT 1
   FROM live_sessions ls
  WHERE ((ls.id = live_pinned_products.session_id) AND (ls.shop_id = auth.uid()))))"
public,live_sessions,Création de live pour les connectés,INSERT,{public},null,(auth.role() = 'authenticated'::text)
public,live_sessions,L'hôte peut supprimer son direct,DELETE,{public},(auth.uid() = host_id),null
public,live_sessions,Modification de son live,UPDATE,{public},(auth.uid() = host_id),null
public,live_sessions,Suppression de son live,DELETE,{public},(auth.uid() = host_id),null
public,live_sessions,Tout le monde peut voir les directs,SELECT,{public},true,null
public,live_sessions,Tout le monde peut voir les lives,SELECT,{public},true,null
public,live_sessions,Un utilisateur peut créer son direct,INSERT,{public},null,(auth.uid() = host_id)
public,live_sessions,live_host_insert,INSERT,{authenticated},null,(host_id = auth.uid())
public,live_sessions,live_host_update,UPDATE,{authenticated},(host_id = auth.uid()),(host_id = auth.uid())
public,live_sessions,live_sessions_select_all,SELECT,{authenticated},true,null
public,live_vote_candidates,Anyone sees candidates,SELECT,{public},true,null
public,live_vote_candidates,Shop owner manages candidates,ALL,{public},"(EXISTS ( SELECT 1
   FROM live_sessions ls
  WHERE ((ls.id = live_vote_candidates.session_id) AND (ls.shop_id = auth.uid()))))","(EXISTS ( SELECT 1
   FROM live_sessions ls
  WHERE ((ls.id = live_vote_candidates.session_id) AND (ls.shop_id = auth.uid()))))"
public,live_votes,Auth vote,ALL,{public},(auth.uid() = voter_id),(auth.uid() = voter_id)
public,lives,Les propriétaires peuvent gérer leurs lives,ALL,{public},"(shop_id IN ( SELECT shops.id
   FROM shops
  WHERE (shops.owner_id = auth.uid())))",null
public,lives,Public read lives,SELECT,{public},true,null
public,lives,Tout le monde peut voir les lives,SELECT,{public},true,null
public,lives,lives_insert_own,INSERT,{authenticated},null,(host_id = auth.uid())
public,lives,lives_no_direct_update,UPDATE,{authenticated},(host_id = auth.uid()),(host_id = auth.uid())
public,lives,lives_select,SELECT,{authenticated},true,null
public,lives,lives_select_all,SELECT,"{anon,authenticated}",true,null
public,lives,lives_update_own,UPDATE,{authenticated},(host_id = auth.uid()),null
public,local_weekly_products,lw_read,SELECT,{public},true,null
public,local_weekly_products,lw_write,ALL,{authenticated},is_thix_moderator(),is_thix_moderator()
public,market_cart_items,cart_delete_own,DELETE,{public},(auth.uid() = user_id),null
public,market_cart_items,cart_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,market_cart_items,cart_read_own,SELECT,{public},(auth.uid() = user_id),null
public,market_cart_items,cart_update_own,UPDATE,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,market_order_items,order_items_insert_own_order,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM market_orders o
  WHERE ((o.id = market_order_items.order_id) AND (o.buyer_id = auth.uid()))))"
public,market_order_items,order_items_read_own_order,SELECT,{public},"(EXISTS ( SELECT 1
   FROM market_orders o
  WHERE ((o.id = market_order_items.order_id) AND (o.buyer_id = auth.uid()))))",null
public,market_orders,orders_insert_own,INSERT,{public},null,(auth.uid() = buyer_id)
public,market_orders,orders_read_own,SELECT,{public},(auth.uid() = buyer_id),null
public,market_orders,orders_update_own,UPDATE,{public},(auth.uid() = buyer_id),(auth.uid() = buyer_id)
public,market_product_media,product_media_delete_owner,DELETE,{public},"(EXISTS ( SELECT 1
   FROM market_products p
  WHERE ((p.id = market_product_media.product_id) AND (p.seller_id = auth.uid()))))",null
public,market_product_media,product_media_insert_owner,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM market_products p
  WHERE ((p.id = market_product_media.product_id) AND (p.seller_id = auth.uid()))))"
public,market_product_media,product_media_read_active_products,SELECT,{public},"(EXISTS ( SELECT 1
   FROM market_products p
  WHERE ((p.id = market_product_media.product_id) AND (p.is_active = true))))",null
public,market_product_media,product_media_update_owner,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM market_products p
  WHERE ((p.id = market_product_media.product_id) AND (p.seller_id = auth.uid()))))","(EXISTS ( SELECT 1
   FROM market_products p
  WHERE ((p.id = market_product_media.product_id) AND (p.seller_id = auth.uid()))))"
public,market_products,products_insert_own,INSERT,{public},null,(auth.uid() = seller_id)
public,market_products,products_read_active,SELECT,{public},(is_active = true),null
public,market_products,products_update_own,UPDATE,{public},(auth.uid() = seller_id),(auth.uid() = seller_id)
public,media_comments,Autoriser l'insertion de commentaires,INSERT,{authenticated},null,(auth.uid() = user_id)
public,media_comments,Autoriser la lecture publique des commentaires,SELECT,{public},true,null
public,media_comments,Enable insert for authenticated users,INSERT,{authenticated},null,true
public,media_comments,Enable read access for all,SELECT,{public},true,null
public,media_comments,Insertion commentaires,INSERT,{public},null,(auth.uid() = user_id)
public,media_comments,Lecture publique commentaires,SELECT,{public},true,null
public,media_comments,Modification de ses propres commentaires,UPDATE,{public},(auth.uid() = user_id),null
public,media_comments,Suppression de ses propres commentaires,DELETE,{public},(auth.uid() = user_id),null
public,media_comments,comments readable by all,SELECT,{public},true,null
public,media_content,Allow full access to authenticated users,ALL,{public},(auth.role() = 'authenticated'::text),(auth.role() = 'authenticated'::text)
public,media_content,Allow public read access to published media,SELECT,{public},(is_published = true),null
public,media_content,Authors can manage their media,ALL,{public},(auth.uid() = user_id),null
public,media_content,Public can view published media,SELECT,{public},(is_published = true),null
public,media_content,Publication autorisée pour les connectés,INSERT,{authenticated},null,(auth.uid() = user_id)
public,media_content,Users can create reposts,INSERT,{public},null,((auth.uid() = user_id) AND (repost_of IS NOT NULL))
public,media_content,Users can view reposts,SELECT,{public},true,null
public,media_likes,likes readable by all,SELECT,{public},true,null
public,media_stats,Insertion des stats par les utilisateurs,INSERT,{authenticated},null,true
public,media_stats,Lecture publique des stats,SELECT,{public},true,null
public,media_stats,Mise à jour des stats par les utilisateurs,UPDATE,{authenticated},true,true
public,media_stats,Permettre l'insertion de stats,INSERT,{authenticated},null,true
public,media_stats,Permettre la mise à jour de stats,UPDATE,{authenticated},true,true
public,media_views,views readable by all,SELECT,{public},true,null
public,medicine_cart,cart_own,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,medicine_order_items,order_items_own,ALL,{public},"(EXISTS ( SELECT 1
   FROM medicine_orders o
  WHERE ((o.id = medicine_order_items.order_id) AND (o.user_id = auth.uid()))))",null
public,medicine_orders,orders_own,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,message_reactions,Users can delete their own reactions,DELETE,{public},(user_id = auth.uid()),null
public,message_reactions,Users can insert reactions,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM messages m
  WHERE ((m.id = message_reactions.message_id) AND is_participant(m.conversation_id, auth.uid()))))"
public,message_reactions,Users can view reactions,SELECT,{public},"(EXISTS ( SELECT 1
   FROM messages m
  WHERE ((m.id = message_reactions.message_id) AND is_participant(m.conversation_id, auth.uid()))))",null
public,message_reactions,react_delete,DELETE,{public},(user_id = auth.uid()),null
public,message_reactions,react_insert,INSERT,{public},null,"((user_id = auth.uid()) AND (EXISTS ( SELECT 1
   FROM messages m
  WHERE ((m.id = message_reactions.message_id) AND is_conversation_member(m.conversation_id)))))"
public,message_reactions,react_select,SELECT,{public},"(EXISTS ( SELECT 1
   FROM messages m
  WHERE ((m.id = message_reactions.message_id) AND is_conversation_member(m.conversation_id))))",null
public,messages,messages_delete_own,DELETE,{authenticated},(sender_id = auth.uid()),null
public,messages,messages_insert_member,INSERT,{authenticated},null,((sender_id = ( SELECT auth.uid() AS uid)) AND is_conversation_member(conversation_id))
public,messages,messages_insert_own,INSERT,{authenticated},null,((sender_id = auth.uid()) AND (receiver_id IS NOT NULL) AND (receiver_id <> auth.uid()))
public,messages,messages_select_authenticated,SELECT,{authenticated},"((sender_id = auth.uid()) OR (receiver_id = auth.uid()) OR (conversation_id IN ( SELECT messages.conversation_id
   FROM conversations
  WHERE (auth.uid() = ANY (conversations.participant_ids)))))",null
public,messages,messages_select_member,SELECT,{authenticated},((sender_id = ( SELECT auth.uid() AS uid)) OR is_conversation_member(conversation_id)),null
public,messages,messages_select_participants,SELECT,{authenticated},((sender_id = auth.uid()) OR (receiver_id = auth.uid())),null
public,messages,messages_update_own,UPDATE,{authenticated},((sender_id = auth.uid()) OR (receiver_id = auth.uid())),((sender_id = auth.uid()) OR (receiver_id = auth.uid()))
public,messages,msg_delete,DELETE,{public},(sender_id = auth.uid()),null
public,messages,msg_insert,INSERT,{public},null,((sender_id = auth.uid()) AND is_conversation_member(conversation_id))
public,messages,msg_select,SELECT,{public},is_conversation_member(conversation_id),null
public,messages,msg_update,UPDATE,{public},is_conversation_member(conversation_id),is_conversation_member(conversation_id)
public,messages,participants_can_mark_delivered,UPDATE,{public},"((EXISTS ( SELECT 1
   FROM conversation_participants cp
  WHERE ((cp.conversation_id = messages.conversation_id) AND (cp.user_id = auth.uid())))) AND (sender_id <> auth.uid()))","(EXISTS ( SELECT 1
   FROM conversation_participants cp
  WHERE ((cp.conversation_id = messages.conversation_id) AND (cp.user_id = auth.uid()))))"
public,mobile_money_accounts,Users own mobile_money,ALL,{authenticated},(auth.uid() = user_id),null
public,moderation_cases,mod_admin_insert,INSERT,{authenticated},null,is_admin()
public,moderation_cases,mod_admin_select,SELECT,{authenticated},is_admin(),null
public,moderation_cases,mod_admin_update,UPDATE,{authenticated},is_admin(),null
public,modules,modules_instructor_all,ALL,{public},"(EXISTS ( SELECT 1
   FROM formations
  WHERE ((formations.id = modules.formation_id) AND (formations.instructor_id = auth.uid()))))","(EXISTS ( SELECT 1
   FROM formations
  WHERE ((formations.id = modules.formation_id) AND (formations.instructor_id = auth.uid()))))"
public,modules,modules_public_read,SELECT,{public},true,null
public,mon_pays_banners,banners_admin_write,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))","(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))"
public,mon_pays_banners,banners_public_read,SELECT,{public},"(COALESCE(is_active, true) = true)",null
public,network_posts,network_posts_admin_select,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text))))",null
public,network_posts,network_posts_admin_update,UPDATE,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text))))","(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text))))"
public,network_posts,posts_owner_all,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,network_posts,posts_public_read,SELECT,{public},true,null
public,news_articles,allow_all_news,ALL,{public},true,true
public,news_push_log,Users see their own push log,SELECT,{public},(auth.uid() = user_id),null
public,news_push_subscriptions,Users manage their own news subscriptions,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,notification_preferences,np_own_all,ALL,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,notification_prefs,prefs_own_all,ALL,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,notifications,Allow insert to notifications,INSERT,{public},null,true
public,notifications,Users can insert own notifications,INSERT,{authenticated},null,(auth.uid() = user_id)
public,notifications,Users can read own notifications,SELECT,{public},(auth.uid() = user_id),null
public,notifications,Users can update own notifications,UPDATE,{authenticated},(auth.uid() = user_id),(auth.uid() = user_id)
public,notifications,Users can update their own notifications,UPDATE,{public},(auth.uid() = user_id),null
public,notifications,Users can view own notifications,SELECT,{authenticated},(auth.uid() = user_id),null
public,notifications,Users can view their own notifications,SELECT,{public},(auth.uid() = user_id),null
public,notifications,notif_all,ALL,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,notifications,notif_own_delete,DELETE,{authenticated},(user_id = auth.uid()),null
public,notifications,notif_own_select,SELECT,{authenticated},(user_id = auth.uid()),null
public,notifications,notif_own_update,UPDATE,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,notifications,notifications_delete_own,DELETE,{authenticated},(user_id = auth.uid()),null
public,notifications,notifications_insert_authenticated,INSERT,{authenticated},null,((sender_id IS NULL) OR (sender_id = auth.uid()))
public,notifications,notifications_select_own,SELECT,{authenticated},(user_id = auth.uid()),null
public,notifications,notifications_update_own,UPDATE,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,order_items,Autoriser l'insertion des articles,INSERT,{authenticated},null,true
public,order_items,Autoriser l'insertion pour les utilisateurs connectés,INSERT,{authenticated},null,true
public,order_items,Autoriser la lecture des articles de la commande,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM orders
  WHERE ((orders.id = order_items.order_id) AND (orders.user_id = auth.uid()))))",null
public,order_items,Les utilisateurs peuvent lire les items de leurs commandes,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM orders
  WHERE ((orders.id = order_items.order_id) AND (orders.user_id = auth.uid()))))",null
public,order_items,Les vendeurs voient les articles de leurs commandes,SELECT,{authenticated},"(order_id IN ( SELECT orders.id
   FROM orders
  WHERE (orders.shop_id IN ( SELECT shops.id
           FROM shops
          WHERE (shops.owner_id = auth.uid())))))",null
public,order_items,Vendeurs voient le detail des commandes,SELECT,{authenticated},"(order_id IN ( SELECT orders.id
   FROM orders
  WHERE (orders.shop_id IN ( SELECT shops.id
           FROM shops
          WHERE (shops.owner_id = auth.uid())))))",null
public,order_items,customer_insert_order_items,INSERT,{authenticated},null,"(EXISTS ( SELECT 1
   FROM orders o
  WHERE ((o.id = order_items.order_id) AND (o.user_id = auth.uid()))))"
public,order_items,customer_read_order_items,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM orders o
  WHERE ((o.id = order_items.order_id) AND (o.user_id = auth.uid()))))",null
public,order_items,oi_insert_customer,INSERT,{authenticated},null,"(EXISTS ( SELECT 1
   FROM orders o
  WHERE ((o.id = order_items.order_id) AND (o.user_id = auth.uid()))))"
public,order_items,oi_select_customer,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM orders o
  WHERE ((o.id = order_items.order_id) AND (o.user_id = auth.uid()))))",null
public,order_items,oi_select_vendor,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM (orders o
     JOIN shops s ON ((s.id = o.shop_id)))
  WHERE ((o.id = order_items.order_id) AND (s.owner_id = auth.uid()))))",null
public,order_items,oi_select_vendor_order,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM orders o
  WHERE ((o.id = order_items.order_id) AND ((o.seller_id = auth.uid()) OR (EXISTS ( SELECT 1
           FROM shops s
          WHERE ((s.id = o.shop_id) AND (s.owner_id = auth.uid()))))))))",null
public,order_items,oi_select_vendor_shop,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM shops s
  WHERE ((s.id = order_items.shop_id) AND (s.owner_id = auth.uid()))))",null
public,order_items,order_items_read_own,SELECT,{public},"(EXISTS ( SELECT 1
   FROM orders o
  WHERE ((o.id = order_items.order_id) AND (o.user_id = auth.uid()))))",null
public,order_items,order_items_select,SELECT,{public},"((EXISTS ( SELECT 1
   FROM orders o
  WHERE ((o.id = order_items.order_id) AND (o.user_id = auth.uid())))) OR (EXISTS ( SELECT 1
   FROM (orders o
     JOIN shops s ON ((s.id = o.shop_id)))
  WHERE ((o.id = order_items.order_id) AND (s.owner_id = auth.uid())))))",null
public,order_items,vendor_read_order_items,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM (orders o
     JOIN shops s ON ((s.id = o.shop_id)))
  WHERE ((o.id = order_items.order_id) AND (s.owner_id = auth.uid()))))",null
public,orders,Les utilisateurs peuvent lire leurs commandes,SELECT,{authenticated},(auth.uid() = user_id),null
public,orders,Les vendeurs voient les commandes de leurs boutiques,SELECT,{authenticated},"(shop_id IN ( SELECT shops.id
   FROM shops
  WHERE (shops.owner_id = auth.uid())))",null
public,orders,Users can cancel own orders,UPDATE,{public},"((user_id = auth.uid()) OR (shop_id IN ( SELECT shops.id
   FROM shops
  WHERE (shops.owner_id = auth.uid()))))",(status = 'cancelled'::order_status)
public,orders,Utilisateurs peuvent annuler leurs propres commandes,UPDATE,{public},(auth.uid() = user_id),(status = 'cancelled'::order_status)
public,orders,Utilisateurs peuvent voir leurs propres commandes,SELECT,{public},(auth.uid() = user_id),null
public,orders,Vendeurs voient leurs commandes,SELECT,{authenticated},"(shop_id IN ( SELECT shops.id
   FROM shops
  WHERE (shops.owner_id = auth.uid())))",null
public,orders,orders_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,orders,orders_read_own,SELECT,{public},(auth.uid() = user_id),null
public,orders,orders_select_own,SELECT,{public},"((auth.uid() = user_id) OR (auth.uid() IN ( SELECT shops.owner_id
   FROM shops
  WHERE (shops.id = orders.shop_id))))",null
public,orders,orders_update_own,UPDATE,{public},"((auth.uid() = user_id) OR (shop_id IN ( SELECT shops.id
   FROM shops
  WHERE (shops.owner_id = auth.uid()))))",true
public,patient_records,Patients manage own records,ALL,{public},((patient_id)::text = (auth.uid())::text),null
public,payment_methods,Users own payment_methods,ALL,{authenticated},(auth.uid() = user_id),null
public,personnes_recherchees,delete_own_alertes,DELETE,{public},(auth.uid() = created_by),null
public,personnes_recherchees,insert_auth,INSERT,{public},null,(auth.uid() = created_by)
public,personnes_recherchees,lecture_alertes_actives,SELECT,{public},(is_active = true),null
public,personnes_recherchees,select_own_alertes,SELECT,{public},((auth.uid() = created_by) OR (is_active = true)),null
public,personnes_recherchees,update_own_alertes,UPDATE,{public},(auth.uid() = created_by),null
public,personnes_recherchees,update_owner,UPDATE,{public},(auth.uid() = created_by),null
public,pharmacies,read all pharmacies,SELECT,{public},true,null
public,pharmacy,pharmacy_read,SELECT,{public},true,null
public,pharmacy_orders,patient create order,INSERT,{public},null,(patient_id = auth.uid())
public,pharmacy_orders,patient read own orders,SELECT,{public},"((patient_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM pharmacies
  WHERE ((pharmacies.id = pharmacy_orders.pharmacy_id) AND (pharmacies.owner_id = auth.uid())))))",null
public,pharmacy_orders,pharma update order,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM pharmacies
  WHERE ((pharmacies.id = pharmacy_orders.pharmacy_id) AND (pharmacies.owner_id = auth.uid()))))",null
public,pharmacy_stock,pharma manage own stock,ALL,{public},"(EXISTS ( SELECT 1
   FROM pharmacies
  WHERE ((pharmacies.id = pharmacy_stock.pharmacy_id) AND (pharmacies.owner_id = auth.uid()))))",null
public,pharmacy_stock,read stock all,SELECT,{public},true,null
public,platform_broadcasts,broadcasts_read,SELECT,{authenticated},(expires_at > now()),null
public,popular_routes,public_read_routes,SELECT,{public},true,null
public,post_likes,likes_delete_own,DELETE,{public},(auth.uid() = user_id),null
public,post_likes,likes_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,post_likes,likes_own,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,post_likes,likes_read_public,SELECT,{public},true,null
public,post_likes,post_likes_all,ALL,{public},true,true
public,post_likes,post_likes_delete_own,DELETE,{authenticated},(auth.uid() = user_id),null
public,post_likes,post_likes_insert_own,INSERT,{authenticated},null,(auth.uid() = user_id)
public,post_likes,post_likes_select_all,SELECT,{public},true,null
public,post_reactions,pr_read,SELECT,{public},true,null
public,post_reactions,pr_write,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,post_reports,All users can report posts,INSERT,{authenticated},null,(auth.uid() = reporter_id)
public,post_reports,Only admins can delete reports,DELETE,{authenticated},is_admin(),null
public,post_reports,Only admins can manage reports,UPDATE,{authenticated},is_admin(),null
public,post_reports,Only admins can view reports,SELECT,{authenticated},is_admin(),null
public,post_reports,post_reports_insert,INSERT,{authenticated},null,(auth.uid() = reporter_id)
public,post_reports,post_reports_insert_own,INSERT,{authenticated},null,(auth.uid() = reporter_id)
public,post_reports,post_reports_select,SELECT,{authenticated},(auth.uid() = reporter_id),null
public,post_reports,post_reports_select_own,SELECT,{authenticated},(auth.uid() = reporter_id),null
public,post_saves,post_saves_delete_own,DELETE,{authenticated},(auth.uid() = user_id),null
public,post_saves,post_saves_insert_own,INSERT,{authenticated},null,(auth.uid() = user_id)
public,post_saves,post_saves_select_own,SELECT,{authenticated},(auth.uid() = user_id),null
public,posts,Authenticated users can create posts,INSERT,{authenticated},null,(auth.uid() = user_id)
public,posts,Lecture securisee des posts,SELECT,{public},"((user_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = posts.user_id) AND (profiles.status = 'active'::text)))))",null
public,posts,Public can count posts,SELECT,{public},true,null
public,posts,Users can delete their own posts,DELETE,{authenticated},(auth.uid() = user_id),null
public,posts,Users can update their own posts,UPDATE,{authenticated},(auth.uid() = user_id),(auth.uid() = user_id)
public,posts,posts_admin_select,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text))))",null
public,posts,posts_admin_update,UPDATE,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text))))","(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text))))"
public,posts,posts_delete,DELETE,{public},(user_id = auth.uid()),null
public,posts,posts_delete_own,DELETE,{authenticated},(auth.uid() = user_id),null
public,posts,posts_insert,INSERT,{public},null,((auth.uid() IS NOT NULL) AND (user_id = auth.uid()))
public,posts,posts_insert_own,INSERT,{authenticated},null,(auth.uid() = user_id)
public,posts,posts_insert_public,INSERT,{public},null,true
public,posts,posts_select,SELECT,{public},"(((is_public = true) OR (user_id = auth.uid())) AND (NOT (EXISTS ( SELECT 1
   FROM blocked_users b
  WHERE (((b.blocker_id = posts.user_id) AND (b.blocked_id = auth.uid())) OR ((b.blocker_id = auth.uid()) AND (b.blocked_id = posts.user_id)))))))",null
public,posts,posts_update,UPDATE,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,posts,posts_update_own,UPDATE,{authenticated},(auth.uid() = user_id),(auth.uid() = user_id)
public,pregnancy_checklist,owner all,ALL,{public},(auth.uid() = user_id),null
public,pregnancy_checklist,patient + medecin lie,ALL,{public},is_linked_to_patient(user_id),is_linked_to_patient(user_id)
public,pregnancy_contractions,contractions insert,INSERT,{public},null,(auth.uid() = user_id)
public,pregnancy_contractions,contractions select,SELECT,{public},is_linked_to_patient(user_id),null
public,pregnancy_contractions,owner all,ALL,{public},(auth.uid() = user_id),null
public,pregnancy_documents,patient + medecin lie,ALL,{public},is_linked_to_patient(user_id),is_linked_to_patient(user_id)
public,pregnancy_followup,grossesse owner,ALL,{public},(auth.uid() = patient_id),(auth.uid() = patient_id)
public,pregnancy_journal,journal all femme,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,pregnancy_journal,journal select,SELECT,{public},is_linked_to_patient(user_id),null
public,pregnancy_journal,owner all,ALL,{public},(auth.uid() = user_id),null
public,pregnancy_kicks,kicks delete,DELETE,{public},(auth.uid() = user_id),null
public,pregnancy_kicks,kicks insert,INSERT,{public},null,(auth.uid() = user_id)
public,pregnancy_kicks,kicks select,SELECT,{public},is_linked_to_patient(user_id),null
public,pregnancy_kicks,owner all,ALL,{public},(auth.uid() = user_id),null
public,pregnancy_profiles,owner all,ALL,{public},(auth.uid() = user_id),null
public,pregnancy_profiles,patient + medecin lie,ALL,{public},is_linked_to_patient(user_id),is_linked_to_patient(user_id)
public,pregnancy_vitals,owner all,ALL,{public},(auth.uid() = user_id),null
public,pregnancy_vitals,patient + medecin lie,ALL,{public},is_linked_to_patient(user_id),is_linked_to_patient(user_id)
public,prescriptions,presc owner,ALL,{public},(auth.uid() = patient_id),(auth.uid() = patient_id)
public,price_alerts,Les utilisateurs peuvent créer des alertes,INSERT,{public},null,(user_id = auth.uid())
public,price_alerts,Les utilisateurs peuvent modifier leurs alertes,UPDATE,{public},(user_id = auth.uid()),null
public,price_alerts,Les utilisateurs peuvent voir leurs alertes,SELECT,{public},(user_id = auth.uid()),null
public,price_alerts,price_alerts_owner,SELECT,{public},(user_id = auth.uid()),null
public,price_alerts,price_alerts_write,ALL,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,private_gallery,pg_delete,DELETE,{public},(user_id = auth.uid()),null
public,private_gallery,pg_insert,INSERT,{public},null,(user_id = auth.uid())
public,private_gallery,pg_select,SELECT,{public},(user_id = auth.uid()),null
public,product_moderation_logs,pm_read,SELECT,{authenticated},true,null
public,product_moderation_logs,pm_write,INSERT,{authenticated},null,(actor_id = auth.uid())
public,products,Allow owners to read their own products,SELECT,{authenticated},"(shop_id IN ( SELECT shops.id
   FROM shops
  WHERE (shops.owner_id = auth.uid())))",null
public,products,Allow public read access to active products,SELECT,{public},((status)::text = 'active'::text),null
public,products,Les propriétaires de boutique peuvent voir leurs produits,SELECT,{public},"(shop_id IN ( SELECT shops.id
   FROM shops
  WHERE (shops.owner_id = auth.uid())))",null
public,products,Les propriétaires peuvent créer des produits,INSERT,{public},null,"(shop_id IN ( SELECT shops.id
   FROM shops
  WHERE (shops.owner_id = auth.uid())))"
public,products,Les propriétaires peuvent modifier leurs produits,UPDATE,{public},"(shop_id IN ( SELECT shops.id
   FROM shops
  WHERE (shops.owner_id = auth.uid())))",null
public,products,Les propriétaires peuvent voir leurs produits,SELECT,{public},"(shop_id IN ( SELECT shops.id
   FROM shops
  WHERE (shops.owner_id = auth.uid())))",null
public,products,Public read active products,SELECT,{public},((status)::text = 'active'::text),null
public,products,Shop owner manage own products,ALL,{public},"(shop_id IN ( SELECT shops.id
   FROM shops
  WHERE (shops.owner_id = auth.uid())))","(shop_id IN ( SELECT shops.id
   FROM shops
  WHERE (shops.owner_id = auth.uid())))"
public,products,Tout le monde peut voir les produits actifs,SELECT,{public},((status)::text = 'active'::text),null
public,products,prod_insert_pending,INSERT,{authenticated},null,(((status)::text = 'pending'::text) OR is_thix_moderator())
public,profile_access_requests,Acces total requetes,ALL,{authenticated},true,true
public,profile_access_requests,masquer_contenu_desactive_profil,SELECT,{public},(is_active_user(profile_id) OR (profile_id = auth.uid())),null
public,profile_details,profile_details_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,profile_details,profile_details_read,SELECT,{public},((user_id = auth.uid()) OR is_profile_public(user_id)),null
public,profile_details,profile_details_select_own,SELECT,{public},(auth.uid() = user_id),null
public,profile_details,profile_details_update_own,UPDATE,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,profile_details,profile_details_write,ALL,{public},((user_id = auth.uid()) AND is_profile_active(auth.uid())),((user_id = auth.uid()) AND is_profile_active(auth.uid()))
public,profile_documents,profile_documents_delete_own,DELETE,{public},(auth.uid() = user_id),null
public,profile_documents,profile_documents_owner,SELECT,{public},(user_id = auth.uid()),null
public,profile_documents,profile_documents_read_own,SELECT,{public},(auth.uid() = user_id),null
public,profile_documents,profile_documents_update_own,UPDATE,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,profile_documents,profile_documents_write,ALL,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,profile_documents,profile_documents_write_own,INSERT,{public},null,(auth.uid() = user_id)
public,profile_education,profile_education_delete_own,DELETE,{public},(auth.uid() = user_id),null
public,profile_education,profile_education_read,SELECT,{public},((user_id = auth.uid()) OR is_profile_public(user_id)),null
public,profile_education,profile_education_read_own,SELECT,{public},(auth.uid() = user_id),null
public,profile_education,profile_education_update_own,UPDATE,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,profile_education,profile_education_write,ALL,{public},((user_id = auth.uid()) AND is_profile_active(auth.uid())),((user_id = auth.uid()) AND is_profile_active(auth.uid()))
public,profile_education,profile_education_write_own,INSERT,{public},null,(auth.uid() = user_id)
public,profile_experience,profile_experience_read,SELECT,{public},((user_id = auth.uid()) OR is_profile_public(user_id)),null
public,profile_experience,profile_experience_write,ALL,{public},((user_id = auth.uid()) AND is_profile_active(auth.uid())),((user_id = auth.uid()) AND is_profile_active(auth.uid()))
public,profile_experiences,profile_experiences_delete_own,DELETE,{public},(auth.uid() = user_id),null
public,profile_experiences,profile_experiences_read_own,SELECT,{public},(auth.uid() = user_id),null
public,profile_experiences,profile_experiences_update_own,UPDATE,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,profile_experiences,profile_experiences_write_own,INSERT,{public},null,(auth.uid() = user_id)
public,profile_languages,profile_languages_delete_own,DELETE,{public},(auth.uid() = user_id),null
public,profile_languages,profile_languages_read,SELECT,{public},((user_id = auth.uid()) OR is_profile_public(user_id)),null
public,profile_languages,profile_languages_read_own,SELECT,{public},(auth.uid() = user_id),null
public,profile_languages,profile_languages_update_own,UPDATE,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,profile_languages,profile_languages_write,ALL,{public},((user_id = auth.uid()) AND is_profile_active(auth.uid())),((user_id = auth.uid()) AND is_profile_active(auth.uid()))
public,profile_languages,profile_languages_write_own,INSERT,{public},null,(auth.uid() = user_id)
public,profile_reports,pr_insert,INSERT,{public},null,(reporter_id = auth.uid())
public,profile_reports,pr_select,SELECT,{public},(reporter_id = auth.uid()),null
public,profile_security_events,profile_security_events_owner,SELECT,{public},(user_id = auth.uid()),null
public,profile_security_events,profile_security_events_read_own,SELECT,{public},(auth.uid() = user_id),null
public,profile_security_events,profile_security_events_write,ALL,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,profile_security_events,profile_security_events_write_own,INSERT,{public},null,(auth.uid() = user_id)
public,profile_security_settings,profile_security_settings_owner,SELECT,{public},(user_id = auth.uid()),null
public,profile_security_settings,profile_security_settings_read_own,SELECT,{public},(auth.uid() = user_id),null
public,profile_security_settings,profile_security_settings_update_own,UPDATE,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,profile_security_settings,profile_security_settings_write,ALL,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,profile_security_settings,profile_security_settings_write_own,INSERT,{public},null,(auth.uid() = user_id)
public,profile_skills,profile_skills_delete_own,DELETE,{public},(auth.uid() = user_id),null
public,profile_skills,profile_skills_read,SELECT,{public},((user_id = auth.uid()) OR is_profile_public(user_id)),null
public,profile_skills,profile_skills_read_own,SELECT,{public},(auth.uid() = user_id),null
public,profile_skills,profile_skills_update_own,UPDATE,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,profile_skills,profile_skills_write,ALL,{public},((user_id = auth.uid()) AND is_profile_active(auth.uid())),((user_id = auth.uid()) AND is_profile_active(auth.uid()))
public,profile_skills,profile_skills_write_own,INSERT,{public},null,(auth.uid() = user_id)
public,profile_transactions,profile_transactions_owner,SELECT,{public},(user_id = auth.uid()),null
public,profile_transactions,profile_transactions_read_own,SELECT,{public},(auth.uid() = user_id),null
public,profile_transactions,profile_transactions_write,ALL,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,profile_transactions,profile_transactions_write_own,INSERT,{public},null,(auth.uid() = user_id)
public,profiles,Public profiles are viewable by everyone,SELECT,{authenticated},true,null
public,profiles,Users can insert their own profile,INSERT,{authenticated},null,(auth.uid() = id)
public,profiles,Users can read own profile,SELECT,{authenticated},(auth.uid() = id),null
public,profiles,Users can update own settings,UPDATE,{authenticated},(auth.uid() = id),(auth.uid() = id)
public,profiles,Users can update their own profile,UPDATE,{authenticated},(auth.uid() = id),(auth.uid() = id)
public,profiles,admin_profiles_select,SELECT,{authenticated},is_admin(),null
public,profiles,admin_profiles_update,UPDATE,{authenticated},is_admin(),is_admin()
public,profiles,profiles_admin_update,UPDATE,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = 'admin'::text))))","(EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = 'admin'::text))))"
public,profiles,profiles_insert,INSERT,{public},null,(id = auth.uid())
public,profiles,profiles_insert_own,INSERT,{authenticated},null,(auth.uid() = id)
public,profiles,profiles_public_read_active_only,SELECT,{authenticated},((account_status = 'active'::text) OR (id = auth.uid())),null
public,profiles,profiles_select,SELECT,{public},true,null
public,profiles,profiles_select_own,SELECT,{authenticated},(id = auth.uid()),null
public,profiles,profiles_update,UPDATE,{public},(id = auth.uid()),(id = auth.uid())
public,profiles,profiles_update_own,UPDATE,{authenticated},(auth.uid() = id),(auth.uid() = id)
public,profiles,profiles_update_own_draft,UPDATE,{authenticated},(id = auth.uid()),"((id = auth.uid()) AND (account_status = ( SELECT p.account_status
   FROM profiles p
  WHERE (p.id = auth.uid()))))"
public,profiles,profiles_update_own_last_sos,UPDATE,{authenticated},(auth.uid() = id),(auth.uid() = id)
public,profiles,profiles_update_self,UPDATE,{public},(auth.uid() = id),(auth.uid() = id)
public,project_context,pc_all,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM projects p
  WHERE ((p.project_code = project_context.project_code) AND (p.user_id = auth.uid()))))","(EXISTS ( SELECT 1
   FROM projects p
  WHERE ((p.project_code = project_context.project_code) AND (p.user_id = auth.uid()))))"
public,project_decisions,pd_all,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM projects p
  WHERE ((p.project_code = project_decisions.project_code) AND (p.user_id = auth.uid()))))","(EXISTS ( SELECT 1
   FROM projects p
  WHERE ((p.project_code = project_decisions.project_code) AND (p.user_id = auth.uid()))))"
public,project_documents,project_documents_delete,DELETE,{authenticated},(user_id = auth.uid()),null
public,project_documents,project_documents_insert,INSERT,{authenticated},null,"((user_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM projects p
  WHERE ((p.project_code = project_documents.project_code) AND (p.user_id = auth.uid())))))"
public,project_documents,project_documents_select,SELECT,{authenticated},"((user_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM projects p
  WHERE ((p.project_code = project_documents.project_code) AND (p.user_id = auth.uid())))))",null
public,project_documents,project_documents_update,UPDATE,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,project_facts,project_facts_delete,DELETE,{authenticated},(user_id = auth.uid()),null
public,project_facts,project_facts_insert,INSERT,"{anon,authenticated}",null,true
public,project_facts,project_facts_select,SELECT,"{anon,authenticated}",true,null
public,project_facts,project_facts_update,UPDATE,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,project_ideas,pi_all,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM projects p
  WHERE ((p.project_code = project_ideas.project_code) AND (p.user_id = auth.uid()))))","(EXISTS ( SELECT 1
   FROM projects p
  WHERE ((p.project_code = project_ideas.project_code) AND (p.user_id = auth.uid()))))"
public,projects,Les utilisateurs peuvent créer leurs projets,INSERT,{public},null,(auth.uid() = user_id)
public,projects,Les utilisateurs peuvent modifier leurs projets,UPDATE,{public},(auth.uid() = user_id),null
public,projects,Les utilisateurs peuvent supprimer leurs projets,DELETE,{public},(auth.uid() = user_id),null
public,projects,Les utilisateurs peuvent voir leurs propres projets,SELECT,{public},(auth.uid() = user_id),null
public,promo_banners,Public read active banners,SELECT,{public},(active = true),null
public,promo_banners,Voir les bannières actives,SELECT,{public},(active = true),null
public,promo_card_banners,promo_banners_delete_admin,DELETE,{authenticated},is_thix_admin(),null
public,promo_card_banners,promo_banners_insert_admin,INSERT,{authenticated},null,is_thix_admin()
public,promo_card_banners,promo_banners_select,SELECT,"{anon,authenticated}",((is_active = true) OR is_thix_admin()),null
public,promo_card_banners,promo_banners_update_admin,UPDATE,{authenticated},is_thix_admin(),is_thix_admin()
public,province_achievements,Allow admin delete achievements,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,province_achievements,Allow admin update achievements,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_achievements,Allow admin write achievements,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_achievements,Allow public read achievements,SELECT,{public},true,null
public,province_achievements,achievements_admin_write,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))","(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))"
public,province_achievements,achievements_public_read,SELECT,{public},true,null
public,province_achievements,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_achievements,thix_prov_read,SELECT,{public},true,null
public,province_administrative,Authenticated write province_administrative,ALL,{authenticated},true,true
public,province_administrative,Public read province_administrative,SELECT,{public},true,null
public,province_administrative_divisions,Allow admin delete admin_divisions,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,province_administrative_divisions,Allow admin update admin_divisions,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_administrative_divisions,Allow admin write admin_divisions,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_administrative_divisions,Allow public read admin_divisions,SELECT,{public},true,null
public,province_administrative_divisions,Autoriser suppression pour admin divisions,DELETE,{public},true,null
public,province_administrative_divisions,Autoriser tout pour admin divisions,ALL,{public},true,true
public,province_administrative_divisions,admin_div_admin_write,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))","(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))"
public,province_administrative_divisions,admin_div_public_read,SELECT,{public},true,null
public,province_administrative_divisions,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_administrative_divisions,thix_prov_read,SELECT,{public},true,null
public,province_budget,read_all,SELECT,{public},true,null
public,province_budget,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_budget,thix_prov_read,SELECT,{public},true,null
public,province_budget,write_auth,ALL,{authenticated},true,true
public,province_budget_priorities,Allow admin delete budget,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,province_budget_priorities,Allow admin update budget,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_budget_priorities,Allow admin write budget,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_budget_priorities,Allow public read budget,SELECT,{public},true,null
public,province_businesses,read_all,SELECT,{public},true,null
public,province_businesses,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_businesses,thix_prov_read,SELECT,{public},true,null
public,province_businesses,write_auth,ALL,{authenticated},true,true
public,province_demographics,read_all,SELECT,{public},true,null
public,province_demographics,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_demographics,thix_prov_read,SELECT,{public},true,null
public,province_demographics,write_auth,ALL,{authenticated},true,true
public,province_documents,read_all,SELECT,{public},true,null
public,province_documents,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_documents,thix_prov_read,SELECT,{public},true,null
public,province_documents,write_auth,ALL,{authenticated},true,true
public,province_economic,Authenticated write province_economic,ALL,{authenticated},true,true
public,province_economic,Public read province_economic,SELECT,{public},true,null
public,province_economic_resources,Allow admin delete economic,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,province_economic_resources,Allow admin update economic,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_economic_resources,Allow admin write economic,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_economic_resources,Allow public read economic,SELECT,{public},true,null
public,province_economic_resources,Autoriser suppression pour economy,DELETE,{public},true,null
public,province_economic_resources,Autoriser tout pour economy,ALL,{public},true,true
public,province_economic_resources,economic_admin_write,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))","(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))"
public,province_economic_resources,economic_public_read,SELECT,{public},true,null
public,province_economic_resources,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_economic_resources,thix_prov_read,SELECT,{public},true,null
public,province_emergency,Authenticated write province_emergency,ALL,{authenticated},true,true
public,province_emergency,Public read province_emergency,SELECT,{public},true,null
public,province_emergency_contacts,Allow admin delete emergency,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,province_emergency_contacts,Allow admin update emergency,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_emergency_contacts,Allow admin write emergency,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_emergency_contacts,Allow public read emergency,SELECT,{public},true,null
public,province_emergency_contacts,Autoriser suppression pour emergencies,DELETE,{public},true,null
public,province_emergency_contacts,Autoriser tout pour emergencies,ALL,{public},true,true
public,province_emergency_contacts,emergency_admin_write,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))","(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))"
public,province_emergency_contacts,emergency_public_read,SELECT,{public},true,null
public,province_emergency_contacts,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_emergency_contacts,thix_prov_read,SELECT,{public},true,null
public,province_engagements,read_all,SELECT,{public},true,null
public,province_engagements,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_engagements,thix_prov_read,SELECT,{public},true,null
public,province_engagements,write_auth,ALL,{authenticated},true,true
public,province_famous_people,read_all,SELECT,{public},true,null
public,province_famous_people,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_famous_people,thix_prov_read,SELECT,{public},true,null
public,province_famous_people,write_auth,ALL,{authenticated},true,true
public,province_gallery_media,gallery_admin_write,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))","(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))"
public,province_gallery_media,gallery_public_read,SELECT,{public},true,null
public,province_gallery_media,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_gallery_media,thix_prov_read,SELECT,{public},true,null
public,province_gastronomy,read_all,SELECT,{public},true,null
public,province_gastronomy,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_gastronomy,thix_prov_read,SELECT,{public},true,null
public,province_gastronomy,write_auth,ALL,{authenticated},true,true
public,province_governments,Allow admin delete governments,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,province_governments,Allow admin update governments,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_governments,Allow admin write governments,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_governments,Allow public read governments,SELECT,{public},true,null
public,province_hymns,read_all,SELECT,{public},true,null
public,province_hymns,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_hymns,thix_prov_read,SELECT,{public},true,null
public,province_hymns,write_auth,ALL,{authenticated},true,true
public,province_media,read_all,SELECT,{public},true,null
public,province_media,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_media,thix_prov_read,SELECT,{public},true,null
public,province_media,write_auth,ALL,{authenticated},true,true
public,province_ministers,Allow admin delete ministers,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,province_ministers,Allow admin update ministers,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_ministers,Allow admin write ministers,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_ministers,Allow public read ministers,SELECT,{public},true,null
public,province_ministers,ministers_admin_write,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))","(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))"
public,province_ministers,ministers_public_read,SELECT,{public},true,null
public,province_ministers,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_ministers,thix_prov_read,SELECT,{public},true,null
public,province_news,read_all,SELECT,{public},true,null
public,province_news,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_news,thix_prov_read,SELECT,{public},true,null
public,province_news,write_auth,ALL,{authenticated},true,true
public,province_products,read_all,SELECT,{public},true,null
public,province_products,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_products,thix_prov_read,SELECT,{public},true,null
public,province_products,write_auth,ALL,{authenticated},true,true
public,province_projects,read_all,SELECT,{public},true,null
public,province_projects,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_projects,thix_prov_read,SELECT,{public},true,null
public,province_projects,write_auth,ALL,{authenticated},true,true
public,province_proverbs,read_all,SELECT,{public},true,null
public,province_proverbs,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_proverbs,thix_prov_read,SELECT,{public},true,null
public,province_proverbs,write_auth,ALL,{authenticated},true,true
public,province_quiz_questions,read_all,SELECT,{public},true,null
public,province_quiz_questions,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_quiz_questions,thix_prov_read,SELECT,{public},true,null
public,province_quiz_questions,write_auth,ALL,{authenticated},true,true
public,province_services,read_all,SELECT,{public},true,null
public,province_services,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_services,thix_prov_read,SELECT,{public},true,null
public,province_services,write_auth,ALL,{authenticated},true,true
public,province_tourism,Allow admin delete tourism,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,province_tourism,Allow admin update tourism,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_tourism,Allow admin write tourism,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,province_tourism,Allow public read tourism,SELECT,{public},true,null
public,province_tourism,Authenticated write province_tourism,ALL,{authenticated},true,true
public,province_tourism,Autoriser suppression pour tourism,DELETE,{public},true,null
public,province_tourism,Autoriser tout pour tourism,ALL,{public},true,true
public,province_tourism,Public read province_tourism,SELECT,{public},true,null
public,province_tourism_sites,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_tourism_sites,thix_prov_read,SELECT,{public},true,null
public,province_tourism_sites,tourism_admin_write,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))","(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))"
public,province_tourism_sites,tourism_public_read,SELECT,{public},true,null
public,province_tribes,read_all,SELECT,{public},true,null
public,province_tribes,thix_prov_admin_write,ALL,{authenticated},is_province_admin(),is_province_admin()
public,province_tribes,thix_prov_read,SELECT,{public},true,null
public,province_tribes,tribes_admin_write,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))","(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))"
public,province_tribes,tribes_public_read,SELECT,{public},true,null
public,province_tribes,write_auth,ALL,{authenticated},true,true
public,provinces,Allow admin delete provinces,DELETE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))",null
public,provinces,Allow admin insert provinces,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,provinces,Allow admin update provinces,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))","(EXISTS ( SELECT 1
   FROM admin_users
  WHERE (admin_users.user_id = auth.uid())))"
public,provinces,Allow public read provinces,SELECT,{public},true,null
public,provinces,Authenticated write provinces,ALL,{authenticated},true,true
public,provinces,Lecture publique provinces,SELECT,{public},true,null
public,provinces,Public read provinces,SELECT,{public},true,null
public,provinces,provinces_admin_write,ALL,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))","(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'super_admin'::text])))))"
public,provinces,provinces_public_read,SELECT,{public},true,null
public,questions,q_delete,DELETE,{authenticated},true,null
public,questions,q_insert,INSERT,{authenticated},null,true
public,questions,q_select,SELECT,{authenticated},true,null
public,questions,q_update,UPDATE,{authenticated},true,true
public,questions,questions_instructor_all,ALL,{public},"(EXISTS ( SELECT 1
   FROM (((evaluations
     JOIN lessons ON ((lessons.id = evaluations.lesson_id)))
     JOIN modules ON ((modules.id = lessons.module_id)))
     JOIN formations ON ((formations.id = modules.formation_id)))
  WHERE ((evaluations.id = questions.evaluation_id) AND (formations.instructor_id = auth.uid()))))","(EXISTS ( SELECT 1
   FROM (((evaluations
     JOIN lessons ON ((lessons.id = evaluations.lesson_id)))
     JOIN modules ON ((modules.id = lessons.module_id)))
     JOIN formations ON ((formations.id = modules.formation_id)))
  WHERE ((evaluations.id = questions.evaluation_id) AND (formations.instructor_id = auth.uid()))))"
public,questions,questions_public_read,SELECT,{public},true,null
public,reels,reels_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,reels,reels_read,SELECT,{public},true,null
public,reported_posts,Reported posts are private,SELECT,{public},(auth.uid() = user_id),null
public,reported_posts,Users can report posts,INSERT,{public},null,(auth.uid() = user_id)
public,reports,reports_insert,INSERT,{authenticated},null,(auth.uid() = reporter_id)
public,reports,reports_select,SELECT,{authenticated},true,null
public,reposts,Reposts are publicly readable,SELECT,{public},true,null
public,reposts,Users can delete own reposts,DELETE,{public},(auth.uid() = user_id),null
public,reposts,Users can insert own reposts,INSERT,{public},null,(auth.uid() = user_id)
public,reposts,reposts_own,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,saved_posts,saved_own,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,saved_posts,saved_posts_delete_own,DELETE,{public},(auth.uid() = user_id),null
public,saved_posts,saved_posts_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,saved_posts,saved_posts_read_own,SELECT,{public},(auth.uid() = user_id),null
public,second_opinion_requests,second owner,ALL,{public},(auth.uid() = patient_id),(auth.uid() = patient_id)
public,security_blocklist,blocklist_admin_delete,DELETE,{authenticated},is_admin(),null
public,security_blocklist,blocklist_admin_insert,INSERT,{authenticated},null,is_admin()
public,security_blocklist,blocklist_admin_select,SELECT,{authenticated},is_admin(),null
public,security_blocklist,blocklist_admin_update,UPDATE,{authenticated},is_admin(),null
public,security_events,sec_events_admin_insert,INSERT,{authenticated},null,(is_admin() AND ((char_length(message) >= 1) AND (char_length(message) <= 500)))
public,security_events,sec_events_admin_select,SELECT,{authenticated},is_admin(),null
public,security_events,sec_events_anon_insert,INSERT,{anon},null,"((event_type = ANY (ARRAY['login_failed'::text, 'login_blocked'::text, 'client_error'::text, 'rate_limit'::text])) AND ((char_length(message) >= 1) AND (char_length(message) <= 500)) AND (source = ANY (ARRAY['mobile_app'::text, 'admin_web'::text])))"
public,security_events,sec_events_user_insert,INSERT,{authenticated},null,"((NOT is_admin()) AND (event_type = ANY (ARRAY['login_failed'::text, 'login_blocked'::text, 'client_error'::text, 'rate_limit'::text, 'suspicious'::text])) AND ((char_length(message) >= 1) AND (char_length(message) <= 500)) AND (source = 'mobile_app'::text))"
public,shop_followers,Les utilisateurs peuvent s'abonner/désabonner,ALL,{public},(user_id = auth.uid()),null
public,shop_followers,Les utilisateurs peuvent voir leurs abonnements,SELECT,{public},(user_id = auth.uid()),null
public,shops,Les propriétaires peuvent créer une boutique,INSERT,{public},null,(owner_id = auth.uid())
public,shops,Les propriétaires peuvent modifier leur boutique,UPDATE,{public},(owner_id = auth.uid()),null
public,shops,Les propriétaires peuvent voir leurs boutiques,SELECT,{public},(owner_id = auth.uid()),null
public,shops,Owner manage own shop,UPDATE,{public},(owner_id = auth.uid()),(owner_id = auth.uid())
public,shops,Public read active shops,SELECT,{public},true,null
public,shops,Public shops read,SELECT,{public},((status)::text = 'active'::text),null
public,shops,Tout le monde peut lire les infos de boutique,SELECT,{authenticated},true,null
public,shops,Tout le monde peut voir les boutiques actives,SELECT,{public},((status)::text = 'active'::text),null
public,shops,shops_delete_own,DELETE,{public},(auth.uid() = owner_id),null
public,shops,shops_insert_own,INSERT,{public},null,(auth.uid() = owner_id)
public,shops,shops_select,SELECT,{public},true,null
public,shops,shops_select_all,SELECT,{public},true,null
public,shops,shops_update_own,UPDATE,{public},(auth.uid() = owner_id),(auth.uid() = owner_id)
public,social_blocks,social_blocks_delete_own,DELETE,{public},(auth.uid() = blocker_id),null
public,social_blocks,social_blocks_insert_own,INSERT,{public},null,(auth.uid() = blocker_id)
public,social_blocks,social_blocks_read_own,SELECT,{public},(auth.uid() = blocker_id),null
public,social_communities,social_communities_insert_own,INSERT,{public},null,(auth.uid() = owner_id)
public,social_communities,social_communities_read_public_or_member,SELECT,{public},"((NOT is_private) OR (EXISTS ( SELECT 1
   FROM social_community_members m
  WHERE ((m.community_id = m.id) AND (m.user_id = auth.uid()) AND (m.status = 'active'::text)))))",null
public,social_community_members,social_members_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,social_community_members,social_members_read_own_or_public,SELECT,{public},"((auth.uid() = user_id) OR (EXISTS ( SELECT 1
   FROM social_communities c
  WHERE ((c.id = social_community_members.community_id) AND (c.is_private = false)))))",null
public,social_connections,social_connections_insert_requester,INSERT,{public},null,(auth.uid() = requester_id)
public,social_connections,social_connections_read_participants,SELECT,{public},((auth.uid() = requester_id) OR (auth.uid() = receiver_id)),null
public,social_connections,social_connections_update_participants,UPDATE,{public},((auth.uid() = requester_id) OR (auth.uid() = receiver_id)),((auth.uid() = requester_id) OR (auth.uid() = receiver_id))
public,social_conversation_members,social_conversation_members_insert_members,INSERT,{public},null,(auth.uid() = user_id)
public,social_conversation_members,social_conversation_members_read_members,SELECT,{public},(auth.uid() = user_id),null
public,social_conversations,social_conversations_insert_owner,INSERT,{public},null,(auth.uid() = created_by)
public,social_conversations,social_conversations_read_members,SELECT,{public},"(EXISTS ( SELECT 1
   FROM social_conversation_members m
  WHERE ((m.conversation_id = m.id) AND (m.user_id = auth.uid()))))",null
public,social_highlights,social_highlights_insert_own,INSERT,{public},null,(auth.uid() = owner_id)
public,social_highlights,social_highlights_read_all,SELECT,{public},true,null
public,social_message_reads,social_message_reads_insert_own,INSERT,{public},null,(auth.uid() = reader_id)
public,social_message_reads,social_message_reads_read_own,SELECT,{public},(auth.uid() = reader_id),null
public,social_messages,social_messages_insert_sender,INSERT,{public},null,(auth.uid() = sender_id)
public,social_messages,social_messages_read_members,SELECT,{public},"(EXISTS ( SELECT 1
   FROM social_conversation_members m
  WHERE ((m.conversation_id = m.conversation_id) AND (m.user_id = auth.uid()))))",null
public,social_notifications,social_notifications_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,social_notifications,social_notifications_read_own,SELECT,{public},(auth.uid() = user_id),null
public,social_notifications,social_notifications_update_own,UPDATE,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,social_post_bookmarks,social_bookmarks_delete_own,DELETE,{public},(auth.uid() = user_id),null
public,social_post_bookmarks,social_bookmarks_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,social_post_bookmarks,social_bookmarks_read_own,SELECT,{public},(auth.uid() = user_id),null
public,social_post_comments,social_comments_insert_own,INSERT,{public},null,(auth.uid() = author_id)
public,social_post_comments,social_comments_read_all,SELECT,{public},true,null
public,social_post_comments,social_comments_update_own,UPDATE,{public},(auth.uid() = author_id),(auth.uid() = author_id)
public,social_post_likes,social_likes_delete_own,DELETE,{public},(auth.uid() = user_id),null
public,social_post_likes,social_likes_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,social_post_likes,social_likes_read_all,SELECT,{public},true,null
public,social_posts,social_posts_admin_select,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text))))",null
public,social_posts,social_posts_admin_update,UPDATE,{authenticated},"(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text))))","(EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text))))"
public,social_posts,social_posts_insert_own,INSERT,{public},null,(auth.uid() = author_id)
public,social_posts,social_posts_read_all,SELECT,{public},true,null
public,social_posts,social_posts_update_own,UPDATE,{public},(auth.uid() = author_id),(auth.uid() = author_id)
public,social_profile_visits,social_profile_visits_insert_authenticated,INSERT,{public},null,((auth.uid() = visitor_user_id) OR (visitor_user_id IS NULL))
public,social_profile_visits,social_profile_visits_read_owner,SELECT,{public},(auth.uid() = profile_user_id),null
public,social_profiles,social_profiles_insert,INSERT,{authenticated},null,(user_id = auth.uid())
public,social_profiles,social_profiles_read,SELECT,{authenticated},true,null
public,social_profiles,social_profiles_update,UPDATE,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,social_reports,social_reports_insert_own,INSERT,{public},null,(auth.uid() = reporter_id)
public,social_reports,social_reports_read_own,SELECT,{public},(auth.uid() = reporter_id),null
public,social_stories,social_stories_insert_own,INSERT,{public},null,(auth.uid() = author_id)
public,social_stories,social_stories_read_active,SELECT,{public},(expires_at > now()),null
public,social_story_views,social_story_views_insert_own,INSERT,{public},null,(auth.uid() = viewer_id)
public,social_story_views,social_story_views_read_own,SELECT,{public},(auth.uid() = viewer_id),null
public,starred_messages,star_all,ALL,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,starred_messages,starred_delete,DELETE,{authenticated},(user_id = auth.uid()),null
public,starred_messages,starred_insert,INSERT,{authenticated},null,(user_id = auth.uid())
public,starred_messages,starred_select,SELECT,{authenticated},(user_id = auth.uid()),null
public,stocks,stocks_read,SELECT,{public},true,null
public,stories,stories_delete,DELETE,{authenticated},(user_id = auth.uid()),null
public,stories,stories_insert,INSERT,{authenticated},null,(user_id = auth.uid())
public,stories,stories_select,SELECT,"{anon,authenticated}",true,null
public,stories,stories_update,UPDATE,{authenticated},(user_id = auth.uid()),null
public,story_likes,skl_delete,DELETE,{authenticated},(user_id = auth.uid()),null
public,story_likes,skl_insert,INSERT,{authenticated},null,(user_id = auth.uid())
public,story_likes,skl_select,SELECT,"{anon,authenticated}",true,null
public,story_views,sv_delete,DELETE,{authenticated},"((viewer_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM stories s
  WHERE ((s.id = story_views.story_id) AND (s.user_id = auth.uid())))))",null
public,story_views,sv_insert,INSERT,{authenticated},null,(viewer_id = auth.uid())
public,story_views,sv_select,SELECT,{authenticated},"((viewer_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM stories s
  WHERE ((s.id = story_views.story_id) AND (s.user_id = auth.uid())))))",null
public,story_views,sv_update,UPDATE,{authenticated},"((viewer_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM stories s
  WHERE ((s.id = story_views.story_id) AND (s.user_id = auth.uid())))))",null
public,supermarket_departments,Departments owner write,ALL,{public},"(EXISTS ( SELECT 1
   FROM shops s
  WHERE ((s.id = supermarket_departments.supermarket_id) AND (s.owner_id = auth.uid()))))","(EXISTS ( SELECT 1
   FROM shops s
  WHERE ((s.id = supermarket_departments.supermarket_id) AND (s.owner_id = auth.uid()))))"
public,supermarket_departments,Departments read,SELECT,{public},"((is_active = true) OR (EXISTS ( SELECT 1
   FROM shops s
  WHERE ((s.id = supermarket_departments.supermarket_id) AND (s.owner_id = auth.uid())))))",null
public,thix_admin_memberships,admin_memberships_select_own,SELECT,{authenticated},(auth.uid() = user_id),null
public,thix_analyses,Enable insert for authenticated users only,INSERT,{authenticated},null,(auth.uid() = user_id)
public,thix_analyses,allow all,ALL,{public},true,true
public,thix_analyses,analyses owner all,ALL,{public},is_project_owner(project_code),is_project_owner(project_code)
public,thix_analyses,thix_analyses_delete,DELETE,{authenticated},(user_id = auth.uid()),null
public,thix_analyses,thix_analyses_insert,INSERT,{authenticated},null,(user_id = auth.uid())
public,thix_analyses,thix_analyses_select,SELECT,{authenticated},(user_id = auth.uid()),null
public,thix_analyses,thix_analyses_update,UPDATE,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,thix_analysis_sources,analysis_sources owner all,ALL,{public},is_project_owner(project_code),is_project_owner(project_code)
public,thix_bp_config,owner_delete_bp_config,DELETE,{public},((auth.uid() = owner_id) OR (owner_id IS NULL)),null
public,thix_bp_config,owner_insert_bp_config,INSERT,{public},null,((auth.uid() = owner_id) OR (owner_id IS NULL))
public,thix_bp_config,owner_select_bp_config,SELECT,{public},((auth.uid() = owner_id) OR (owner_id IS NULL)),null
public,thix_bp_config,owner_update_bp_config,UPDATE,{public},((auth.uid() = owner_id) OR (owner_id IS NULL)),null
public,thix_bp_documents,bp_docs_all,ALL,{public},true,true
public,thix_bp_documents,bp_docs_insert,INSERT,{public},null,((auth.uid() = owner_id) OR (owner_id IS NULL))
public,thix_bp_documents,bp_docs_select,SELECT,{public},((auth.uid() = owner_id) OR (owner_id IS NULL)),null
public,thix_bp_documents,bp_docs_update,UPDATE,{public},((auth.uid() = owner_id) OR (owner_id IS NULL)),null
public,thix_chat_chats,Users can view their own chats,SELECT,{public},(participants ? (auth.uid())::text),null
public,thix_chat_messages,allow all,ALL,{public},true,true
public,thix_chat_messages,chat owner all,ALL,{public},is_project_owner(project_code),is_project_owner(project_code)
public,thix_chat_participants,chat_participants_select_co_members,SELECT,{public},"(chat_id IN ( SELECT thix_chat_participants_1.chat_id
   FROM thix_chat_participants thix_chat_participants_1
  WHERE (thix_chat_participants_1.user_id = auth.uid())))",null
public,thix_chat_participants,chat_participants_select_own,SELECT,{public},(user_id = auth.uid()),null
public,thix_chat_participants,chat_participants_update_own,UPDATE,{public},(user_id = auth.uid()),(user_id = auth.uid())
public,thix_document_chunks,allow all,ALL,{public},true,true
public,thix_document_chunks,chunks owner all,ALL,{public},is_project_owner(project_code),is_project_owner(project_code)
public,thix_documents,allow all,ALL,{public},true,true
public,thix_documents,documents owner all,ALL,{public},is_project_owner(project_code),is_project_owner(project_code)
public,thix_event_bookings,thix_event_bookings_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,thix_event_bookings,thix_event_bookings_read_own,SELECT,{public},(auth.uid() = user_id),null
public,thix_event_favorites,thix_event_favorites_delete_own,DELETE,{public},(auth.uid() = user_id),null
public,thix_event_favorites,thix_event_favorites_insert_own,INSERT,{public},null,(auth.uid() = user_id)
public,thix_event_favorites,thix_event_favorites_read_own,SELECT,{public},(auth.uid() = user_id),null
public,thix_events,thix_events_insert_own,INSERT,{public},null,((organizer_id IS NULL) OR (auth.uid() = organizer_id))
public,thix_events,thix_events_read_published,SELECT,{public},(is_published = true),null
public,thix_events,thix_events_update_own,UPDATE,{public},((organizer_id IS NULL) OR (auth.uid() = organizer_id)),((organizer_id IS NULL) OR (auth.uid() = organizer_id))
public,thix_execution_budget,budget_all,ALL,{public},true,true
public,thix_execution_compliance,allow all,ALL,{public},true,true
public,thix_execution_experiments,allow all,ALL,{public},true,true
public,thix_execution_finances,allow all,ALL,{public},true,true
public,thix_execution_finances,allow_all_finances,ALL,{public},true,true
public,thix_execution_goals,allow all,ALL,{public},true,true
public,thix_execution_goals,allow_all_goals,ALL,{public},true,true
public,thix_execution_projects,allow all,ALL,{public},true,true
public,thix_execution_projects,allow_all_exec_projects,ALL,{public},true,true
public,thix_execution_reports,allow all,ALL,{public},true,true
public,thix_execution_risks,allow all,ALL,{public},true,true
public,thix_execution_risks,allow_all_risks,ALL,{public},true,true
public,thix_execution_roadmap,allow all,ALL,{public},true,true
public,thix_execution_roadmap,allow_all_roadmap,ALL,{public},true,true
public,thix_execution_snapshots,allow all,ALL,{public},true,true
public,thix_execution_suppliers,allow all,ALL,{public},true,true
public,thix_execution_suppliers,allow_all_suppliers,ALL,{public},true,true
public,thix_execution_tasks,allow all,ALL,{public},true,true
public,thix_execution_tasks,allow_all_tasks,ALL,{public},true,true
public,thix_execution_team,allow all,ALL,{public},true,true
public,thix_execution_team,allow_all_team,ALL,{public},true,true
public,thix_insights,insights owner all,ALL,{public},is_project_owner(project_code),is_project_owner(project_code)
public,thix_investments,user can view own investments,ALL,{public},"(thix_id = ( SELECT profiles.thix_id
   FROM profiles
  WHERE (profiles.id = auth.uid())))",null
public,thix_loans,user can view own loans,ALL,{public},"(thix_id = ( SELECT profiles.thix_id
   FROM profiles
  WHERE (profiles.id = auth.uid())))",null
public,thix_objets,Lecture publique des objets,SELECT,{public},true,null
public,thix_objets,Propriétaire peut modifier,UPDATE,{public},(auth.uid() = user_id),null
public,thix_objets,Propriétaire peut supprimer,DELETE,{public},(auth.uid() = user_id),null
public,thix_objets,Utilisateur peut déclarer un objet,INSERT,{public},null,((auth.uid() = user_id) OR (auth.uid() IS NOT NULL))
public,thix_opportunities,allow all,ALL,{public},true,true
public,thix_opportunities,opps owner all,ALL,{public},is_project_owner(project_code),is_project_owner(project_code)
public,thix_project_facts,allow all,ALL,{public},true,true
public,thix_project_facts,facts owner all,ALL,{public},is_project_owner(project_code),is_project_owner(project_code)
public,thix_project_memories,allow all,ALL,{public},true,true
public,thix_project_memories,memories owner all,ALL,{public},is_project_owner(project_code),is_project_owner(project_code)
public,thix_project_questions,questions owner all,ALL,{public},is_project_owner(project_code),is_project_owner(project_code)
public,thix_projects,allow all,ALL,{public},true,true
public,thix_projects,allow_all_projects,ALL,{public},true,true
public,thix_projects,owner delete,DELETE,{public},(owner_id = auth.uid()),null
public,thix_projects,owner insert,INSERT,{public},null,(owner_id = auth.uid())
public,thix_projects,owner select,SELECT,{public},(owner_id = auth.uid()),null
public,thix_projects,owner update,UPDATE,{public},(owner_id = auth.uid()),null
public,thix_reports,allow all,ALL,{public},true,true
public,thix_reports,reports owner all,ALL,{public},is_project_owner(project_code),is_project_owner(project_code)
public,thix_risks,risks owner all,ALL,{public},is_project_owner(project_code),is_project_owner(project_code)
public,thix_savings,user can view own savings,ALL,{public},"(thix_id = ( SELECT profiles.thix_id
   FROM profiles
  WHERE (profiles.id = auth.uid())))",null
public,thix_sos_contacts,sos_contacts_owner,ALL,{public},(auth.uid() = owner_id),(auth.uid() = owner_id)
public,thix_sos_events,sos_events_insert_owner,INSERT,{authenticated},null,"(EXISTS ( SELECT 1
   FROM thix_sos_incidents i
  WHERE ((i.id = thix_sos_events.incident_id) AND ((i.victim_id = auth.uid()) OR ((i.chat_conversation_id IS NOT NULL) AND (EXISTS ( SELECT 1
           FROM conversation_participants cp
          WHERE ((cp.conversation_id = i.chat_conversation_id) AND (cp.user_id = auth.uid())))))))))"
public,thix_sos_events,sos_events_select_rescue,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM thix_sos_incidents i
  WHERE ((i.id = thix_sos_events.incident_id) AND ((i.victim_id = auth.uid()) OR ((i.chat_conversation_id IS NOT NULL) AND (EXISTS ( SELECT 1
           FROM conversation_participants cp
          WHERE ((cp.conversation_id = i.chat_conversation_id) AND (cp.user_id = auth.uid())))))))))",null
public,thix_sos_events,sos_events_via_incident,ALL,{public},"(EXISTS ( SELECT 1
   FROM thix_sos_incidents i
  WHERE ((i.id = thix_sos_events.incident_id) AND (i.victim_id = auth.uid()))))",null
public,thix_sos_events,thix_sos_events_insert_rescue,INSERT,{authenticated},null,"(EXISTS ( SELECT 1
   FROM thix_sos_incidents i
  WHERE ((i.id = thix_sos_events.incident_id) AND ((i.victim_id = auth.uid()) OR ((i.chat_conversation_id IS NOT NULL) AND (EXISTS ( SELECT 1
           FROM conversation_participants cp
          WHERE ((cp.conversation_id = i.chat_conversation_id) AND (cp.user_id = auth.uid())))))))))"
public,thix_sos_events,thix_sos_events_select_rescue,SELECT,{authenticated},"(EXISTS ( SELECT 1
   FROM thix_sos_incidents i
  WHERE ((i.id = thix_sos_events.incident_id) AND ((i.victim_id = auth.uid()) OR ((i.chat_conversation_id IS NOT NULL) AND (EXISTS ( SELECT 1
           FROM conversation_participants cp
          WHERE ((cp.conversation_id = i.chat_conversation_id) AND (cp.user_id = auth.uid())))))))))",null
public,thix_sos_incidents,sos_incidents_select_rescue,SELECT,{authenticated},"((victim_id = auth.uid()) OR ((chat_conversation_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM conversation_participants cp
  WHERE ((cp.conversation_id = thix_sos_incidents.chat_conversation_id) AND (cp.user_id = auth.uid()))))))",null
public,thix_sos_incidents,sos_incidents_victim,ALL,{public},(auth.uid() = victim_id),(auth.uid() = victim_id)
public,thix_sos_incidents,thix_sos_incidents_select_rescue,SELECT,{authenticated},"((victim_id = auth.uid()) OR ((chat_conversation_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM conversation_participants cp
  WHERE ((cp.conversation_id = thix_sos_incidents.chat_conversation_id) AND (cp.user_id = auth.uid()))))))",null
public,thix_sos_locations,sos_locations_via_incident,ALL,{public},"(EXISTS ( SELECT 1
   FROM thix_sos_incidents i
  WHERE ((i.id = thix_sos_locations.incident_id) AND (i.victim_id = auth.uid()))))",null
public,thix_tontines,user can view own tontines,ALL,{public},"(thix_id = ( SELECT profiles.thix_id
   FROM profiles
  WHERE (profiles.id = auth.uid())))",null
public,thix_transactions,own tx,ALL,{public},"(thix_id = ( SELECT profiles.thix_id
   FROM profiles
  WHERE (profiles.id = auth.uid())))",null
public,thix_transactions,user can view own transactions,SELECT,{public},"(thix_id = ( SELECT profiles.thix_id
   FROM profiles
  WHERE (profiles.id = auth.uid())))",null
public,thix_vendor_documents,vendor_docs_all,ALL,{public},true,true
public,thix_vendor_payments,vendor_payments_all,ALL,{public},true,true
public,thix_wallets,thix_wallets_select_own,SELECT,{authenticated},"(thix_id = ( SELECT profiles.thix_id
   FROM profiles
  WHERE (profiles.id = auth.uid())))",null
public,thix_weeding_budgets,thix_weeding_budgets_delete,DELETE,{authenticated},true,null
public,thix_weeding_budgets,thix_weeding_budgets_insert,INSERT,{authenticated},null,true
public,thix_weeding_budgets,thix_weeding_budgets_select,SELECT,{authenticated},true,null
public,thix_weeding_budgets,thix_weeding_budgets_update,UPDATE,{authenticated},true,true
public,thix_weeding_checklist,thix_weeding_checklist_delete,DELETE,{authenticated},true,null
public,thix_weeding_checklist,thix_weeding_checklist_insert,INSERT,{authenticated},null,true
public,thix_weeding_checklist,thix_weeding_checklist_select,SELECT,{authenticated},true,null
public,thix_weeding_checklist,thix_weeding_checklist_update,UPDATE,{authenticated},true,true
public,thix_weeding_expenses,thix_weeding_expenses_delete,DELETE,{authenticated},true,null
public,thix_weeding_expenses,thix_weeding_expenses_insert,INSERT,{authenticated},null,true
public,thix_weeding_expenses,thix_weeding_expenses_select,SELECT,{authenticated},true,null
public,thix_weeding_expenses,thix_weeding_expenses_update,UPDATE,{authenticated},true,true
public,thix_weeding_gallery,thix_weeding_gallery_delete,DELETE,{authenticated},true,null
public,thix_weeding_gallery,thix_weeding_gallery_insert,INSERT,{authenticated},null,true
public,thix_weeding_gallery,thix_weeding_gallery_select,SELECT,{authenticated},true,null
public,thix_weeding_gallery,thix_weeding_gallery_update,UPDATE,{authenticated},true,true
public,thix_weeding_gift_contributions,contrib_insert,INSERT,"{anon,authenticated}",null,true
public,thix_weeding_gift_contributions,contrib_select,SELECT,"{anon,authenticated}",true,null
public,thix_weeding_gifts,gifts_insert_public,INSERT,"{anon,authenticated}",null,true
public,thix_weeding_gifts,gifts_select_public,SELECT,"{anon,authenticated}",true,null
public,thix_weeding_gifts,gifts_update_public,UPDATE,"{anon,authenticated}",true,true
public,thix_weeding_gifts,public read gifts,SELECT,{public},true,null
public,thix_weeding_guestbook,Permettre l'insertion aux invités,INSERT,{public},null,true
public,thix_weeding_guestbook,Permettre la lecture publique du livre d'or,SELECT,{public},true,null
public,thix_weeding_guestbook,Permettre la mise à jour des likes,UPDATE,{public},true,null
public,thix_weeding_guestbook,guestbook_delete,DELETE,{authenticated},true,null
public,thix_weeding_guestbook,guestbook_insert,INSERT,"{anon,authenticated}",null,true
public,thix_weeding_guestbook,guestbook_select,SELECT,"{anon,authenticated}",true,null
public,thix_weeding_guestbook,guestbook_update,UPDATE,"{anon,authenticated}",true,true
public,thix_weeding_guestbook,thix_weeding_guestbook_delete,DELETE,{authenticated},true,null
public,thix_weeding_guestbook,thix_weeding_guestbook_insert,INSERT,{authenticated},null,true
public,thix_weeding_guestbook,thix_weeding_guestbook_public_insert,INSERT,{anon},null,true
public,thix_weeding_guestbook,thix_weeding_guestbook_public_select,SELECT,{anon},(is_approved = true),null
public,thix_weeding_guestbook,thix_weeding_guestbook_select,SELECT,{authenticated},true,null
public,thix_weeding_guestbook,thix_weeding_guestbook_update,UPDATE,{authenticated},true,true
public,thix_weeding_guestbook_likes,likes_delete,DELETE,"{anon,authenticated}",true,null
public,thix_weeding_guestbook_likes,likes_insert,INSERT,"{anon,authenticated}",null,true
public,thix_weeding_guestbook_likes,likes_select,SELECT,"{anon,authenticated}",true,null
public,thix_weeding_guests,Guest can update own RSVP,UPDATE,{public},(user_id = auth.uid()),null
public,thix_weeding_guests,Owner can update guests,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM thix_weeding_weddings w
  WHERE ((w.id = thix_weeding_guests.wedding_id) AND (w.owner_id = auth.uid()))))",null
public,thix_weeding_guests,thix_weeding_guests_delete,DELETE,{authenticated},true,null
public,thix_weeding_guests,thix_weeding_guests_insert,INSERT,{authenticated},null,true
public,thix_weeding_guests,thix_weeding_guests_select,SELECT,{authenticated},true,null
public,thix_weeding_guests,thix_weeding_guests_update,UPDATE,{authenticated},true,true
public,thix_weeding_hall_items,hall_items_read,SELECT,"{anon,authenticated}",true,null
public,thix_weeding_hall_items,hall_items_write,ALL,{authenticated},true,true
public,thix_weeding_hall_layout,hall_layout_read,SELECT,"{anon,authenticated}",true,null
public,thix_weeding_hall_layout,hall_layout_write,ALL,{authenticated},true,true
public,thix_weeding_home_featured,featured_admin,ALL,{authenticated},thix_weeding_is_admin(),thix_weeding_is_admin()
public,thix_weeding_home_featured,featured_read,SELECT,"{anon,authenticated}",true,null
public,thix_weeding_home_hero,hero_admin_delete,DELETE,{authenticated},thix_weeding_is_admin(),null
public,thix_weeding_home_hero,hero_admin_insert,INSERT,{authenticated},null,thix_weeding_is_admin()
public,thix_weeding_home_hero,hero_admin_update,UPDATE,{authenticated},thix_weeding_is_admin(),thix_weeding_is_admin()
public,thix_weeding_home_hero,hero_read,SELECT,"{anon,authenticated}",true,null
public,thix_weeding_info_blocks,info_owner_write,ALL,{authenticated},thix_weeding_is_owner(wedding_id),thix_weeding_is_owner(wedding_id)
public,thix_weeding_info_blocks,info_read,SELECT,"{anon,authenticated}",(is_published OR thix_weeding_is_owner(wedding_id)),null
public,thix_weeding_menu_diets,Users can manage their own diet,ALL,{public},(auth.uid() = user_id),null
public,thix_weeding_menu_items,menu_owner_write,ALL,{authenticated},thix_weeding_is_owner(wedding_id),thix_weeding_is_owner(wedding_id)
public,thix_weeding_menu_items,menu_public_all,ALL,{public},true,true
public,thix_weeding_menu_items,menu_public_delete,DELETE,{public},true,null
public,thix_weeding_menu_items,menu_public_read,SELECT,{public},true,null
public,thix_weeding_menu_items,menu_public_update,UPDATE,{public},true,true
public,thix_weeding_menu_items,menu_public_write,INSERT,{public},null,true
public,thix_weeding_menu_items,menu_read,SELECT,"{anon,authenticated}",(is_published OR thix_weeding_is_owner(wedding_id)),null
public,thix_weeding_menu_votes,Enable delete for own votes,DELETE,{public},(auth.uid() = user_id),null
public,thix_weeding_menu_votes,Enable insert for authenticated users,INSERT,{public},null,(auth.uid() = user_id)
public,thix_weeding_menu_votes,Enable read access for all users,SELECT,{public},true,null
public,thix_weeding_messages,thix_weeding_messages_delete,DELETE,{authenticated},true,null
public,thix_weeding_messages,thix_weeding_messages_insert,INSERT,{authenticated},null,true
public,thix_weeding_messages,thix_weeding_messages_public_insert,INSERT,{anon},null,true
public,thix_weeding_messages,thix_weeding_messages_select,SELECT,{authenticated},true,null
public,thix_weeding_messages,thix_weeding_messages_update,UPDATE,{authenticated},true,true
public,thix_weeding_offers,offers_owner_all,ALL,{authenticated},thix_weeding_owns_provider(provider_id),thix_weeding_owns_provider(provider_id)
public,thix_weeding_offers,offers_public_read,SELECT,"{anon,authenticated}",(is_active = true),null
public,thix_weeding_payments,thix_weeding_payments_delete,DELETE,{authenticated},true,null
public,thix_weeding_payments,thix_weeding_payments_insert,INSERT,{authenticated},null,true
public,thix_weeding_payments,thix_weeding_payments_select,SELECT,{authenticated},true,null
public,thix_weeding_payments,thix_weeding_payments_update,UPDATE,{authenticated},true,true
public,thix_weeding_planning,thix_weeding_planning_delete,DELETE,{authenticated},true,null
public,thix_weeding_planning,thix_weeding_planning_insert,INSERT,{authenticated},null,true
public,thix_weeding_planning,thix_weeding_planning_select,SELECT,{authenticated},true,null
public,thix_weeding_planning,thix_weeding_planning_update,UPDATE,{authenticated},true,true
public,thix_weeding_playlist,playlist_delete,DELETE,{authenticated},(thix_weeding_is_owner(wedding_id) OR ((requested_by = auth.uid()) AND (status = 'pending'::text))),null
public,thix_weeding_playlist,playlist_insert,INSERT,"{anon,authenticated}",null,true
public,thix_weeding_playlist,playlist_owner_update,UPDATE,{authenticated},thix_weeding_is_owner(wedding_id),thix_weeding_is_owner(wedding_id)
public,thix_weeding_playlist,playlist_read,SELECT,"{anon,authenticated}","(((status = ANY (ARRAY['approved'::text, 'played'::text])) AND (priority <> 'do_not_play'::text)) OR (requested_by = auth.uid()) OR thix_weeding_is_owner(wedding_id))",null
public,thix_weeding_playlist_votes,playlist_votes_own,SELECT,{authenticated},(user_id = auth.uid()),null
public,thix_weeding_programme,public read programme,SELECT,{public},true,null
public,thix_weeding_provider_offers,offers_public_delete,DELETE,{public},true,null
public,thix_weeding_provider_offers,offers_public_insert,INSERT,{public},null,true
public,thix_weeding_provider_offers,offers_public_read,SELECT,{public},true,null
public,thix_weeding_provider_offers,offers_public_update,UPDATE,{public},true,true
public,thix_weeding_provider_reservations,reservations_auth_insert,INSERT,{authenticated},null,true
public,thix_weeding_provider_reservations,reservations_involved_read,SELECT,{authenticated},"((EXISTS ( SELECT 1
   FROM thix_weeding_providers p
  WHERE ((p.id = thix_weeding_provider_reservations.provider_id) AND (p.user_id = auth.uid())))) OR (EXISTS ( SELECT 1
   FROM thix_weeding_weddings w
  WHERE ((w.id = thix_weeding_provider_reservations.wedding_id) AND (w.owner_id = auth.uid())))))",null
public,thix_weeding_provider_reservations,reservations_involved_update,UPDATE,{authenticated},"((EXISTS ( SELECT 1
   FROM thix_weeding_providers p
  WHERE ((p.id = thix_weeding_provider_reservations.provider_id) AND (p.user_id = auth.uid())))) OR (EXISTS ( SELECT 1
   FROM thix_weeding_weddings w
  WHERE ((w.id = thix_weeding_provider_reservations.wedding_id) AND (w.owner_id = auth.uid())))))",null
public,thix_weeding_provider_reservations,reservations_public_all,ALL,{public},true,true
public,thix_weeding_provider_services,Public can view services,SELECT,{public},true,null
public,thix_weeding_provider_tasks,tasks_involved_read,SELECT,{authenticated},"((EXISTS ( SELECT 1
   FROM thix_weeding_providers p
  WHERE ((p.id = thix_weeding_provider_tasks.provider_id) AND (p.user_id = auth.uid())))) OR (EXISTS ( SELECT 1
   FROM thix_weeding_weddings w
  WHERE ((w.id = thix_weeding_provider_tasks.wedding_id) AND (w.owner_id = auth.uid())))))",null
public,thix_weeding_provider_tasks,tasks_involved_update,UPDATE,{authenticated},"((EXISTS ( SELECT 1
   FROM thix_weeding_providers p
  WHERE ((p.id = thix_weeding_provider_tasks.provider_id) AND (p.user_id = auth.uid())))) OR (EXISTS ( SELECT 1
   FROM thix_weeding_weddings w
  WHERE ((w.id = thix_weeding_provider_tasks.wedding_id) AND (w.owner_id = auth.uid())))))",null
public,thix_weeding_provider_tasks,tasks_public_all,ALL,{public},true,true
public,thix_weeding_provider_tasks,tasks_staff_insert,INSERT,{authenticated},null,"((assigned_by = auth.uid()) OR (EXISTS ( SELECT 1
   FROM thix_weeding_weddings w
  WHERE ((w.id = thix_weeding_provider_tasks.wedding_id) AND (w.owner_id = auth.uid())))))"
public,thix_weeding_providers,Allow insert for all,INSERT,{public},null,true
public,thix_weeding_providers,providers_own_delete,DELETE,{authenticated},(auth.uid() = user_id),null
public,thix_weeding_providers,providers_own_insert,INSERT,{authenticated},null,(auth.uid() = user_id)
public,thix_weeding_providers,providers_own_update,UPDATE,{authenticated},"((auth.uid() = user_id) OR (EXISTS ( SELECT 1
   FROM thix_weeding_weddings w
  WHERE (w.owner_id = auth.uid()))))","((auth.uid() = user_id) OR (EXISTS ( SELECT 1
   FROM thix_weeding_weddings w
  WHERE (w.owner_id = auth.uid()))))"
public,thix_weeding_providers,providers_owner_all,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,thix_weeding_providers,providers_public_insert,INSERT,{public},null,true
public,thix_weeding_providers,providers_public_read,SELECT,{public},true,null
public,thix_weeding_providers,providers_public_update,UPDATE,{public},true,true
public,thix_weeding_rsvp,public insert rsvp,INSERT,{public},null,true
public,thix_weeding_rsvp,public read rsvp,SELECT,{public},true,null
public,thix_weeding_seen,seen_own,ALL,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,thix_weeding_staff_members,Owners can delete staff members,DELETE,{public},"(EXISTS ( SELECT 1
   FROM thix_weeding_weddings w
  WHERE ((w.id = thix_weeding_staff_members.wedding_id) AND (w.owner_id = auth.uid()))))",null
public,thix_weeding_staff_members,Owners can insert staff members,INSERT,{public},null,"(EXISTS ( SELECT 1
   FROM thix_weeding_weddings w
  WHERE ((w.id = thix_weeding_staff_members.wedding_id) AND (w.owner_id = auth.uid()))))"
public,thix_weeding_staff_members,Owners can view staff members,SELECT,{public},"(EXISTS ( SELECT 1
   FROM thix_weeding_weddings w
  WHERE ((w.id = thix_weeding_staff_members.wedding_id) AND (w.owner_id = auth.uid()))))",null
public,thix_weeding_staff_members,staff_mem_delete,DELETE,{authenticated},((user_id = auth.uid()) OR thix_weeding_is_wedding_owner(wedding_id)),null
public,thix_weeding_staff_members,staff_mem_insert,INSERT,{authenticated},null,thix_weeding_is_wedding_owner(wedding_id)
public,thix_weeding_staff_members,staff_mem_select,SELECT,{authenticated},((user_id = auth.uid()) OR thix_weeding_is_wedding_owner(wedding_id)),null
public,thix_weeding_staff_members,staff_mem_update,UPDATE,{authenticated},thix_weeding_is_wedding_owner(wedding_id),thix_weeding_is_wedding_owner(wedding_id)
public,thix_weeding_staff_requests,Owners can manage requests,ALL,{public},"(EXISTS ( SELECT 1
   FROM thix_weeding_weddings w
  WHERE ((w.id = thix_weeding_staff_requests.wedding_id) AND (w.owner_id = auth.uid()))))",null
public,thix_weeding_staff_requests,Owners can update requests,UPDATE,{public},"(EXISTS ( SELECT 1
   FROM thix_weeding_weddings w
  WHERE ((w.id = thix_weeding_staff_requests.wedding_id) AND (w.owner_id = auth.uid()))))",null
public,thix_weeding_staff_requests,Owners can view requests,SELECT,{public},"(EXISTS ( SELECT 1
   FROM thix_weeding_weddings w
  WHERE ((w.id = thix_weeding_staff_requests.wedding_id) AND (w.owner_id = auth.uid()))))",null
public,thix_weeding_staff_requests,Users can insert own staff requests,INSERT,{authenticated},null,(auth.uid() = user_id)
public,thix_weeding_staff_requests,Users can insert requests,INSERT,{public},null,(auth.uid() = user_id)
public,thix_weeding_staff_requests,Users can read own staff requests,SELECT,{authenticated},(auth.uid() = user_id),null
public,thix_weeding_staff_requests,Users can view own requests,SELECT,{public},(auth.uid() = user_id),null
public,thix_weeding_staff_requests,staff_req_delete,DELETE,{authenticated},(user_id = auth.uid()),null
public,thix_weeding_staff_requests,staff_req_insert,INSERT,{authenticated},null,(user_id = auth.uid())
public,thix_weeding_staff_requests,staff_req_select,SELECT,{authenticated},((user_id = auth.uid()) OR thix_weeding_is_wedding_owner(wedding_id)),null
public,thix_weeding_staff_requests,staff_req_update,UPDATE,{authenticated},((user_id = auth.uid()) OR thix_weeding_is_wedding_owner(wedding_id)),((user_id = auth.uid()) OR thix_weeding_is_wedding_owner(wedding_id))
public,thix_weeding_vendor_packages,thix_weeding_vendor_packages_delete,DELETE,{authenticated},true,null
public,thix_weeding_vendor_packages,thix_weeding_vendor_packages_insert,INSERT,{authenticated},null,true
public,thix_weeding_vendor_packages,thix_weeding_vendor_packages_select,SELECT,{authenticated},true,null
public,thix_weeding_vendor_packages,thix_weeding_vendor_packages_update,UPDATE,{authenticated},true,true
public,thix_weeding_vendor_requests,vreq_public_delete,DELETE,{public},true,null
public,thix_weeding_vendor_requests,vreq_public_insert,INSERT,{public},null,true
public,thix_weeding_vendor_requests,vreq_public_read,SELECT,{public},true,null
public,thix_weeding_vendor_requests,vreq_public_update,UPDATE,{public},true,true
public,thix_weeding_vendors,thix_weeding_vendors_delete,DELETE,{authenticated},true,null
public,thix_weeding_vendors,thix_weeding_vendors_insert,INSERT,{authenticated},null,true
public,thix_weeding_vendors,thix_weeding_vendors_select,SELECT,{authenticated},true,null
public,thix_weeding_vendors,thix_weeding_vendors_update,UPDATE,{authenticated},true,true
public,thix_weeding_weddings,thix_weeding_weddings_delete,DELETE,{authenticated},true,null
public,thix_weeding_weddings,thix_weeding_weddings_insert,INSERT,{authenticated},null,true
public,thix_weeding_weddings,thix_weeding_weddings_select,SELECT,{authenticated},true,null
public,thix_weeding_weddings,thix_weeding_weddings_update,UPDATE,{authenticated},true,true
public,thix_weeding_weddings,weddings_staff_select,SELECT,{authenticated},thix_weeding_is_staff_member(id),null
public,tier_limits,tier_limits_read,SELECT,{public},true,null
public,tourism_activities,tourism_activities_d,DELETE,{public},((owner_id = auth.uid()) OR tourism_is_admin()),null
public,tourism_activities,tourism_activities_i,INSERT,{public},null,((auth.uid() IS NOT NULL) AND (((owner_id = auth.uid()) AND (status = 'pending'::text)) OR tourism_is_admin()))
public,tourism_activities,tourism_activities_r,SELECT,{public},((status = 'approved'::text) OR (owner_id = auth.uid()) OR tourism_is_admin()),null
public,tourism_activities,tourism_activities_u,UPDATE,{public},((owner_id = auth.uid()) OR tourism_is_admin()),(((owner_id = auth.uid()) AND (status = 'pending'::text)) OR tourism_is_admin())
public,tourism_agencies,tourism_agencies_d,DELETE,{public},((owner_id = auth.uid()) OR tourism_is_admin()),null
public,tourism_agencies,tourism_agencies_i,INSERT,{public},null,((auth.uid() IS NOT NULL) AND (((owner_id = auth.uid()) AND (status = 'pending'::text)) OR tourism_is_admin()))
public,tourism_agencies,tourism_agencies_r,SELECT,{public},((status = 'approved'::text) OR (owner_id = auth.uid()) OR tourism_is_admin()),null
public,tourism_agencies,tourism_agencies_u,UPDATE,{public},((owner_id = auth.uid()) OR tourism_is_admin()),(((owner_id = auth.uid()) AND (status = 'pending'::text)) OR tourism_is_admin())
public,tourism_bookings,tb_i,INSERT,{public},null,(user_id = auth.uid())
public,tourism_bookings,tb_r,SELECT,{public},((user_id = auth.uid()) OR (provider_id = auth.uid()) OR tourism_is_admin()),null
public,tourism_bookings,tb_u,UPDATE,{public},((user_id = auth.uid()) OR (provider_id = auth.uid()) OR tourism_is_admin()),null
public,tourism_circuits,tourism_circuits_d,DELETE,{public},((owner_id = auth.uid()) OR tourism_is_admin()),null
public,tourism_circuits,tourism_circuits_i,INSERT,{public},null,((auth.uid() IS NOT NULL) AND (((owner_id = auth.uid()) AND (status = 'pending'::text)) OR tourism_is_admin()))
public,tourism_circuits,tourism_circuits_r,SELECT,{public},((status = 'approved'::text) OR (owner_id = auth.uid()) OR tourism_is_admin()),null
public,tourism_circuits,tourism_circuits_u,UPDATE,{public},((owner_id = auth.uid()) OR tourism_is_admin()),(((owner_id = auth.uid()) AND (status = 'pending'::text)) OR tourism_is_admin())
public,tourism_guides,tourism_guides_d,DELETE,{public},((owner_id = auth.uid()) OR tourism_is_admin()),null
public,tourism_guides,tourism_guides_i,INSERT,{public},null,((auth.uid() IS NOT NULL) AND (((owner_id = auth.uid()) AND (status = 'pending'::text)) OR tourism_is_admin()))
public,tourism_guides,tourism_guides_r,SELECT,{public},((status = 'approved'::text) OR (owner_id = auth.uid()) OR tourism_is_admin()),null
public,tourism_guides,tourism_guides_u,UPDATE,{public},((owner_id = auth.uid()) OR tourism_is_admin()),(((owner_id = auth.uid()) AND (status = 'pending'::text)) OR tourism_is_admin())
public,tourism_hero,tourism_hero_r,SELECT,{public},true,null
public,tourism_hero,tourism_hero_w,ALL,{public},tourism_is_admin(),tourism_is_admin()
public,tourism_sites,tourism_sites_d,DELETE,{public},((owner_id = auth.uid()) OR tourism_is_admin()),null
public,tourism_sites,tourism_sites_i,INSERT,{public},null,tourism_is_admin()
public,tourism_sites,tourism_sites_r,SELECT,{public},((status = 'approved'::text) OR (owner_id = auth.uid()) OR tourism_is_admin()),null
public,tourism_sites,tourism_sites_u,UPDATE,{public},((owner_id = auth.uid()) OR tourism_is_admin()),(((owner_id = auth.uid()) AND (status = 'pending'::text)) OR tourism_is_admin())
public,tourism_videos,tourism_videos_d,DELETE,{public},((owner_id = auth.uid()) OR tourism_is_admin()),null
public,tourism_videos,tourism_videos_i,INSERT,{public},null,tourism_is_admin()
public,tourism_videos,tourism_videos_r,SELECT,{public},((status = 'approved'::text) OR (owner_id = auth.uid()) OR tourism_is_admin()),null
public,tourism_videos,tourism_videos_u,UPDATE,{public},((owner_id = auth.uid()) OR tourism_is_admin()),(((owner_id = auth.uid()) AND (status = 'pending'::text)) OR tourism_is_admin())
public,transactions,transactions_self,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,user_device_tokens,Users manage their own device tokens,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,user_presence,Users can insert own presence,INSERT,{public},null,(user_id = auth.uid())
public,user_presence,Users can update own presence,UPDATE,{public},(user_id = auth.uid()),null
public,user_presence,Users can view others presence,SELECT,{public},true,null
public,user_presence,Users can view own presence,SELECT,{public},(user_id = auth.uid()),null
public,user_presence,presence_select,SELECT,{public},(auth.uid() IS NOT NULL),null
public,user_presence,presence_update,UPDATE,{public},(user_id = auth.uid()),null
public,user_presence,presence_write,INSERT,{public},null,(user_id = auth.uid())
public,user_progress,user_progress_instructor_read,SELECT,{public},"(EXISTS ( SELECT 1
   FROM ((lessons
     JOIN modules ON ((modules.id = lessons.module_id)))
     JOIN formations ON ((formations.id = modules.formation_id)))
  WHERE ((lessons.id = user_progress.lesson_id) AND (formations.instructor_id = auth.uid()))))",null
public,user_progress,user_progress_user_all,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,user_reports,Users can report others,INSERT,{authenticated},null,(auth.uid() = reporter_id)
public,user_roles,allow_all_user_roles,ALL,{public},true,true
public,user_status_reactions,status_reactions_delete_own,DELETE,{public},(user_id = auth.uid()),null
public,user_status_reactions,status_reactions_select,SELECT,{public},true,null
public,user_status_reactions,status_reactions_update_own,UPDATE,{public},(user_id = auth.uid()),null
public,user_status_reactions,status_reactions_upsert_own,INSERT,{public},null,(user_id = auth.uid())
public,user_status_views,status_views_insert_own,INSERT,{public},null,(viewer_id = auth.uid())
public,user_status_views,status_views_select_own_status,SELECT,{public},"((viewer_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM user_statuses s
  WHERE ((s.id = user_status_views.status_id) AND (s.user_id = auth.uid())))))",null
public,user_statuses,statuses_insert_own,INSERT,{public},null,(user_id = auth.uid())
public,user_statuses,statuses_select_connections,SELECT,{public},"((is_deleted = false) AND (expires_at > now()) AND ((user_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM connections c
  WHERE (((c.user1_id = auth.uid()) AND (c.user2_id = user_statuses.user_id)) OR ((c.user2_id = auth.uid()) AND (c.user1_id = user_statuses.user_id)))))))",null
public,user_statuses,statuses_update_own,UPDATE,{public},(user_id = auth.uid()),null
public,users,users_insert_own,INSERT,{authenticated},null,(auth.uid() = id)
public,users,users_select_own,SELECT,{authenticated},(auth.uid() = id),null
public,users,users_update_own,UPDATE,{authenticated},(auth.uid() = id),(auth.uid() = id)
public,vaccinations,vaccin owner,ALL,{public},(auth.uid() = patient_id),(auth.uid() = patient_id)
public,vault_locks,Manage own vault lock,ALL,{authenticated},(auth.uid() = user_id),(auth.uid() = user_id)
public,vault_locks,Users can manage their own vault lock,ALL,{public},(auth.uid() = user_id),(auth.uid() = user_id)
public,videos,videos_instructor_all,ALL,{public},"(EXISTS ( SELECT 1
   FROM ((lessons
     JOIN modules ON ((modules.id = lessons.module_id)))
     JOIN formations ON ((formations.id = modules.formation_id)))
  WHERE ((lessons.id = videos.lesson_id) AND (formations.instructor_id = auth.uid()))))","(EXISTS ( SELECT 1
   FROM ((lessons
     JOIN modules ON ((modules.id = lessons.module_id)))
     JOIN formations ON ((formations.id = modules.formation_id)))
  WHERE ((lessons.id = videos.lesson_id) AND (formations.instructor_id = auth.uid()))))"
public,videos,videos_public_read,SELECT,{public},true,null
public,visa_config,visa_config_read,SELECT,{public},true,null
public,visa_overrides,visa_overrides_read,SELECT,{public},true,null
public,visa_process,visa_process_own,ALL,{authenticated},(user_id = auth.uid()),(user_id = auth.uid())
public,waiting_queue,Autoriser l'insertion dans la file d'attente,INSERT,{authenticated},null,true
public,waiting_queue,Autoriser la lecture de la file d'attente,SELECT,{authenticated},true,null
public,wallets,Users own wallet,ALL,{authenticated},(auth.uid() = user_id),null
public,wedding_orders,Allow read orders,SELECT,{authenticated},true,null
public,wedding_orders,Allow update orders,UPDATE,{authenticated},true,null
public,wedding_orders,orders_insert_open,INSERT,{public},null,true
public,wishlist,Les utilisateurs peuvent ajouter à leur wishlist,INSERT,{public},null,(user_id = auth.uid())
public,wishlist,Les utilisateurs peuvent supprimer de leur wishlist,DELETE,{public},(user_id = auth.uid()),null
public,wishlist,Les utilisateurs peuvent voir leur wishlist,SELECT,{public},(user_id = auth.uid()),null
