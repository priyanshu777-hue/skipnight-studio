-- IDs from any country: which country the document is from. A 2-letter code from the photo upload, a name from the automatic check.
alter table public.profiles add column if not exists id_doc_country text;
