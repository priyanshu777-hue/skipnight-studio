# Legal pages content for SkipNight. Plain-English drafts — have a lawyer review before launch.
# Fill the CONFIG values; anything in [BRACKETS] is still missing.
CONFIG = dict(
  company="Red Flag Homes Network Private Limited",
  address="Flat No. 985, GH 14, Paschim Vihar, Sunder Vihar, New Delhi 110087, India",
  cin="U55109DC2026PTC472046", phone="+91 88813 06632", person="Priyanshu, Founder",
  email="support@skipnight.com", whatsapp="",
  grievance_name="SkipNight Grievance Officer", grievance_email="support@skipnight.com",
  updated="31 December 2026",
)
C = CONFIG
MAIL = f'<a href="mailto:{C["email"]}">{C["email"]}</a>'
TEL = f'<a href="tel:{"".join(x for x in C["phone"] if x.isdigit() or x=="+")}">{C["phone"]}</a>'
def foot(terms="/terms.html"):
    # Priyanshu's choice (31 December 2026): the footer says only this, and the address, company number and phone are in the terms, section 14.
    # Indian companies are asked to show those on the home page too (rule 26, Companies (Incorporation) Rules 2014), so the name leads straight there.
    return f'© <a href="{terms}#company">{C["company"]}</a>. All rights reserved.'
row = lambda *c: "<tr>"+"".join(f"<{'th' if i==0 else 'td'}>{x}</{'th' if i==0 else 'td'}>" for i,x in enumerate(c))+"</tr>"
IDS = {"First hour on us":"first-hour", "company details":"company"}
def sec(h, *ps): return "<h2"+"".join(f' id="{v}"' for k,v in IDS.items() if k in h)+f">{h}</h2>" + "".join(p if p.startswith("<") else f"<p>{p}</p>" for p in ps)
def ul(*items): return "<ul>" + "".join(f"<li>{i}</li>" for i in items) + "</ul>"

TERMS = ("Terms of Service", "The rules for using SkipNight to book or host homes by the hour.", [
 sec("1. Who we are", f"SkipNight is run by {C['company']} (\"SkipNight\", \"we\"). The address, phone number and company number are in <a href=\"#company\">section 14</a>. SkipNight is launching first in India and will open in more countries; where we operate through a local company, that company is named in your booking confirmation and invoice. SkipNight is an online marketplace. Homes are listed and provided by independent hosts, not by SkipNight. We connect guests and hosts, check identities, and collect SkipNight's own fees online. Guests pay the host's share directly to the host at check-in."),
 sec("2. Who can use SkipNight", "You must be at least 18 and able to enter a binding contract. You must give true information and keep your account secure. One person, one account."),
 sec("3. Identity checks", "Guests must verify a government ID before check-in. Hosts are checked before their home goes live. Verification lowers risk but is not a guarantee about anyone's behaviour."),
 sec("4. Booking a slot", ul(
   "Homes are booked in 3, 6 or 12-hour slots, inside the hours each host sets. A cleaning gap is kept after every booking.",
   "The price you see before booking is the full price: the host's slot price, any extras you add, and SkipNight's 8% guest service fee on the slot. Taxes are included where they apply.",
   "You pay in two parts. <b>Online, to confirm:</b> SkipNight's fees (the 8% service fee plus the host's 12% fee), about 20% of the stay price. If you came through the host's own link, this can be less (see 6B). <b>At the home, at check-in:</b> the rest (the host's share) directly to the host, by cash or UPI. SkipNight does not collect or hold the host's share, so ask the host for a receipt for that part.",
   "Prices are set by the host in the home's local currency. You may see an estimate in your own currency; you are charged in the home's currency and your bank sets the exchange rate.",
   "Times shown are local to the home.",
   "Some homes confirm instantly. Others need the host to accept your request first; you are not charged unless they accept, and you then have 12 hours to pay.",
   "A booking is confirmed only when payment succeeds. Unpaid holds are released automatically.",
   "The exact address and arrival details are shared after confirmation.")),
 sec("5. Payments", "Payments are processed by an RBI-authorised payment gateway. SkipNight does not store your card or UPI details. Online, SkipNight collects only its own fees. You pay the host's share straight to the host at check-in."),
 sec("6. Cancellations and refunds", "Each home shows its cancellation policy before you book. Refunds follow our <a href=\"/refunds.html\">Cancellation &amp; Refund Policy</a>."),
 sec("6A. First hour on us", ul(
   "On homes with the First hour free badge, or with the FIRSTHOUR code or 200 reward points on other homes, the first hour of your slot is free, up to a maximum of ₹500 per booking. If one hour costs more than ₹500, you pay the difference. The code and points come out of SkipNight's own fees, so on lower-priced 3-hour slots they can take off less than a full hour. You see the exact amount before you book.",
   "One first-hour offer per booking. If a home already gives the first hour free, the code and points are not added on top and stay unused for another home.",
   "The FIRSTHOUR code can be used once per account. It has no cash value and cannot be transferred.",
   "We may change or end this offer at any time; bookings already confirmed keep the offer they were booked with. We may cancel the offer on bookings that misuse it, such as several accounts for one person.")),
 sec("6B. Links from hosts and partners", ul(
   "Hosts and partners (such as photographers, decorators and event planners) can share their own SkipNight links, when these plans are open. The price of a home is the same with or without a link. What hosts get is in the <a href=\"/rewards-terms\">reward terms</a>.",
   "If you open a host's link before you have booked with that host, saved one of their homes or written to them on SkipNight, you count as that host's own guest. The host then pays SkipNight a lower fee, and you pay a smaller part online and the rest at the door. The total stays the same. Codes, points and credit don't work on that host's homes; they stay on your account for other homes.",
   "If you open a partner's link before your first booking, the partner may get a share of SkipNight's fee for the bookings you make in the next 12 months. The partner sees the date, the price and whether the booking counted. They don't see your name, your contact details or which home it was.")),
 sec("6C. If you are a partner", ul(
   "You need a SkipNight account and must be at least 18. Your current share and the rules are on your Partner page. The share of a booking is fixed when the booking is made.",
   "Your share counts when the visit is over, the booking was paid through SkipNight, the guest's ID was checked and no money was given back. It is never more than half of what SkipNight earns from the booking. Your own bookings, bookings at your own homes and bookings through a host's own link don't count.",
   "We pay by bank transfer or UPI once ₹500 or more is due, and hold back tax where the law requires it.",
   "Don't send spam, don't advertise under SkipNight's name and don't pretend to be SkipNight. We may pause a link and refuse to pay for bookings that aren't real or that break these rules. We tell you why.",
   "We may change or end the partner plan at any time. What you have already earned stays yours.")),
 sec("7. Your responsibilities as a guest", ul(
   "Stay within the guest limit and the booked time. Leave on time so the next guest can arrive.",
   "Follow the house rules and the law. No illegal activity, no events larger than the home allows, no smoking where it isn't allowed.",
   "Treat the home with care. You are responsible for damage caused during your slot by you or your group.",
   "Report problems to the host and to us during your slot so we can help.")),
 sec("8. Messages and paying outside SkipNight", "Use SkipNight to message and pay. Phone numbers, emails and links are hidden until a booking is confirmed. Asking for or making payment outside SkipNight is not allowed and removes our protection for that booking."),
 sec("9. Reviews", "Reviews must be honest and about your own stay. Both sides' reviews are published together, or after 14 days. We may remove reviews that are abusive, share personal information, are fake or break the law. We do not remove reviews just because they are negative."),
 sec("10. Suspension", "We may suspend or close accounts that break these terms, put others at risk, or act fraudulently. We may cancel affected bookings and refund guests."),
 sec("11. Our responsibility", "We work to keep SkipNight safe and running, but the homes are provided by hosts. To the extent the law allows, SkipNight is not liable for indirect losses, and our total liability for any booking is limited to the amount paid for that booking. Nothing here limits rights you have under Indian consumer law."),
 sec("12. Law and disputes", "For bookings of homes in India, these terms are governed by the laws of India and the courts of New Delhi have jurisdiction. For homes in other countries, the law of the country where the home is located applies to the stay, and you keep any mandatory consumer rights of the country you live in (for example in the EU, UK or US states). Please contact us first — most problems can be fixed quickly."),
 sec("12A. Local rules", "Hosts and guests must follow local laws where the home is, including short-stay registration, guest registration or ID checks, taxes and quiet hours. Some countries add extra terms, which we show before you book."),
 sec("13. Changes", "We may update these terms. If changes are important we will tell you before they apply. Using SkipNight after that means you accept them."),
 sec("14. Contact and company details", "<table><tbody>"+row("Company",C['company'])+row("Address",C['address'])+row("Company number (CIN)",C['cin'])+row("Phone",TEL)+row("Email",MAIL)+row("Complaints",f"{C['person']}, is our Grievance Officer. We acknowledge complaints within 24 hours and resolve them within 30 days.")+"</tbody></table>", f"See also the <a href=\"/privacy.html\">Privacy Policy</a> and the <a href=\"/host-agreement.html\">Host Agreement</a>."),
])

PRIVACY = ("Privacy Policy", "How SkipNight collects, uses and protects your personal data, under India's Digital Personal Data Protection Act, 2023.", [
 sec("1. Who is responsible", f"{C['company']} is the Data Fiduciary (data controller) for SkipNight. Its address and phone number are in <a href=\"/terms.html#company\">our terms</a>. This policy is written to meet India's Digital Personal Data Protection Act, 2023, and, for users outside India, the EU/UK GDPR and US state privacy laws such as the California Consumer Privacy Act. Questions or complaints: our Grievance Officer at {C['grievance_email']}."),
 sec("2. What we collect", ul(
   "<b>Account:</b> name, email, phone number, profile photo (optional), language and currency choice.",
   "<b>Identity check (guests and hosts):</b> your name, the type of document, the country it is from and the result. In the automatic check, our partner Didit takes a photo of your ID and a selfie, compares them and tells us the result. If you send a photo to our team instead, we keep that photo.",
   "<b>Hosts:</b> home address and map location, photos, payout details (bank account and IFSC or UPI ID), PAN for tax records, optional GSTIN.",
   "<b>Bookings and payments:</b> what you booked and paid, refunds, and the payment reference from our payment gateway. We never receive your full card or UPI PIN.",
   "<b>Messages and reviews</b> you send on SkipNight.",
   "<b>Links you came through:</b> if you open a link from a host or a partner, your browser remembers it for 30 days. When you log in, we save on your account who sent you, so the right host or partner gets the credit.",
   "<b>Partners:</b> business name, what you do, city, web link, payout details and PAN for tax records.",
   "<b>Technical:</b> basic device and log information needed to run and secure the service.")),
 sec("3. Why we use it", ul(
   "To create your account, verify identities, and keep guests and hosts safe.",
   "To take bookings, collect payments, pay hosts, and issue refunds.",
   "To send booking messages, alerts and receipts (in the app, by email and, if you allow it, WhatsApp).",
   "To prevent fraud, enforce our terms and meet legal, tax and accounting duties.",
   "To improve SkipNight. We do not sell your personal data."),
   "We process data on the basis of your consent and for the legitimate uses the DPDP Act allows, such as performing the booking you asked for and complying with law."),
 sec("4. Who we share it with", ul(
   "<b>The other side of your booking:</b> hosts see a guest's first name, group size and messages; guests see the host's first name, the home, and — after confirmation — the exact address and arrival guide.",
   "<b>Service providers</b> who process data for us under contract: Supabase (database and storage, servers in Mumbai, India), Didit (automatic identity checks, servers in the European Union), our payment gateway (payments), our email provider, Meta (WhatsApp messages, if you opt in), and OpenStreetMap (maps).",
   "<b>Weather:</b> the forecast for a home comes from the Norwegian Meteorological Institute (MET Norway). Our server asks for it with the rough position of the home. Nothing about you is sent.",
   "<b>Your location:</b> on your trip page you can see how far away you are. Your phone works that out while the page is open. Your location isn't sent to us or saved.",
   "<b>Hosts and partners who sent you:</b> a host sees that you booked through their link. A partner sees the date and price of the booking, not your name or the home.",
   "<b>Authorities</b> when the law requires it.")),
 sec("4A. International transfers", "Our main database is in India. If you book or host in another country, your data may be processed there and by our service providers abroad. We use contracts with recognised safeguards (such as the EU Standard Contractual Clauses) when the law requires them."),
 sec("5. How long we keep it", "We keep account data while your account is open. Booking, payment and tax records are kept for as long as Indian law requires (usually 8 years). ID photos sent to our team are kept only as long as needed for verification, safety and legal duties such as police requests. We delete yours when you ask us or when you close your account, unless the law requires us to keep it. Photos from the automatic identity check stay with Didit for up to one year. Messages are kept while the account is open."),
 sec("6. Your rights", ul(
   "Ask for a summary of your data and how we use it.",
   "Correct or update your data (most of it you can edit in your profile).",
   "Withdraw consent and ask us to erase your data, unless we must keep it by law. Withdrawing may mean you can no longer book or host.",
   "Nominate someone to exercise your rights if you die or cannot act.",
   "If you are in the EU or UK: you also have the right to object, to restrict processing and to data portability, and to complain to your local data protection authority.",
   "If you are in California or another US state with a privacy law: you can ask to know, delete or correct your data, and we do not sell or share personal data for cross-context advertising. We will not treat you differently for using these rights.",
   f"Complain to our Grievance Officer ({C['grievance_email']}). We reply within 30 days. If you are not satisfied, you may complain to the Data Protection Board of India.")),
 sec("7. Security", "Data is encrypted in transit, access is limited by strict database rules so people only see what they need, ID images are private, and every staff action is logged. No system is perfectly secure; if a breach affects you, we will tell you and the authorities as the law requires."),
 sec("8. Children", "SkipNight is for adults. We do not knowingly collect data from anyone under 18 (or the age of majority where you live, if higher)."),
 sec("8A. Cookies", "We use only the storage needed to keep you logged in and remember your language, your currency, the homes you looked at and, for 30 days, the host or partner whose link you opened. If we add analytics or advertising cookies, we will ask for your consent first where the law requires it."),
 sec("9. Changes", "We will post updates here and tell you about important changes."),
])

REFUNDS = ("Cancellation & Refund Policy", "What happens to your money if a booking is cancelled, changed or goes wrong.", [
 sec("1. If you cancel (guest)", "One simple policy for every home. It covers what you paid online to confirm (you haven't paid the host yet):",
  "<table><thead><tr><th>When you cancel</th><th>Refund of what you paid online</th></tr></thead><tbody>"
  "<tr><td>24 hours or more before the slot</td><td>Full refund</td></tr>"
  "<tr><td>Less than 24 hours before, or you don't show up</td><td>No refund. Half goes to the host to cover the blocked hours.</td></tr></tbody></table>"),
 sec("2. Requests and unpaid holds", "If a host hasn't accepted your request yet, or you haven't paid, you can withdraw at no cost. Nothing is charged."),
 sec("3. If the host cancels", "You get a full refund of everything you paid online. You owe the host nothing. We will try to help you find another home."),
 sec("4. If something is wrong when you arrive", "Tell the host and us (in the app or by email) within the first hour of your slot, with photos. If the home is unsafe, can't be accessed, or is very different from the listing, we may give a full or partial refund. Problems reported after the slot ends can be harder to verify."),
 sec("5. No-shows and late arrival", "If you don't arrive, the online payment is not refunded and half of it goes to the host. If you arrive late, the slot still ends at the booked time and you still pay the host the full amount due."),
 sec("6. How and when refunds arrive", "Refunds go back to the original payment method through our payment provider (in India; local providers in other countries), in the currency you paid. After we send a refund, banks usually take 5–7 working days to show it. You can see refund status in Trips."),
 sec("6A. Your legal rights", "This policy does not remove any rights you have under the consumer law of your country, such as statutory refund rights where a service is not provided as described."),
 sec("7. Contact", f"{MAIL} · {TEL}. The company's address is in <a href=\"/terms.html#company\">our terms</a>."),
])

HOST = ("Host Agreement", "The terms for listing a home on SkipNight. These apply in addition to the Terms of Service.", [
 sec("1. Your right to host", "You confirm you are at least 18 and own the home or have written permission to rent it out by the hour, and that hosting doesn't break your lease, society rules, insurance or local law. You are responsible for any registrations, licences and permissions your city requires."),
 sec("2. An accurate listing", "Photos, description, amenities, guest limit, prices and house rules must be true and current. Disclose outdoor security cameras, noise monitors and any safety hazards. Cameras or recording devices inside the home are not allowed."),
 sec("3. Going live", "Once your ID is verified, your home goes live as soon as you publish it. SkipNight may review any listing at any time, ask for changes, or remove it."),
 sec("3a. Welcoming every guest", "SkipNight is couple friendly. You must not refuse, cancel or charge more because guests are an unmarried couple, or because of their religion, caste, gender, sexual orientation, disability or where they are from. You may ask guests to show the ID they verified with at check-in, and you may enforce your published guest limit and house rules."),
 sec("3b. First-hour offer (optional)", "You can join the First-hour offer from Pricing in the host app. If you do, your home shows the First hour free badge and every guest gets the first hour of their slot free, up to ₹500. No code is needed. The discount comes off the amount the guest pays you at check-in; SkipNight's fees are unchanged. You can leave the offer at any time; bookings already made keep the discount."),
 sec("4. Fees", "Listing is free. SkipNight keeps a 12% host fee on each booking's slot price and on extras. Guests pay a separate 8% service fee to SkipNight. Guests pay both fees online when they book. Fees may change with 30 days' notice and won't affect bookings already confirmed. A lower fee can apply to guests you bring yourself (see 4A)."),
 sec("4A. Your own link", "When this plan is open, your host page shows a link of your own and the fee you pay on guests who come through it. A guest counts as yours when they open your link before they have booked with you, saved one of your homes or written to you on SkipNight. After that they stay your guest. The fee of a booking is fixed when the booking is made.", "The link is for guests you bring yourself. Don't send it to people who found you on SkipNight, and don't ask them to book again through it. We may charge the normal fee, or stop your link, when it is used that way. When the plan ends, new bookings cost the normal fee again."),
 sec("4B. Rewards", ul(
   "SkipNight can offer rewards to hosts, such as a joining bonus, cash, a trip, a badge or a better place in search. The amounts of today and the full rules are in the <a href=\"/rewards-terms\">reward terms</a>, which are part of this agreement. You get each reward once.",
   "Only finished bookings in Indian rupees count, when they were paid through SkipNight by a guest whose ID was checked and no money was given back. Bookings with yourself, and bookings made only to get a reward, don't count.",
   "A person at SkipNight checks every reward before it is paid. We can say no when bookings aren't real or the rules were broken, and we tell you why.",
   "Rewards are never more than half of what SkipNight has earned from the bookings behind them. If that isn't enough yet, the reward waits.",
   "You ask for a reward with the Withdraw button in your host page. We pay by bank transfer or UPI. When the law requires it we hold back tax, and we need your PAN for that.",
   "We may change or end a plan at any time. A reward you have already reached keeps the amount it had that day.")),
 sec("5. Getting paid", "Guests pay you directly at check-in: the slot price plus extras, minus the host fee, normally 12% (the app shows the exact amount for every booking). SkipNight never holds your money. You must not ask a guest for more than the amount shown. Your UPI ID is shown to confirmed guests so they can pay you. Tax deductions (such as TDS) are made where the law requires."),
 sec("6. Taxes", "You are responsible for declaring your hosting income and paying your own taxes. SkipNight charges GST, VAT or sales tax on its fees where applicable, and may collect or withhold taxes (such as TDS in India, or occupancy and tourist taxes elsewhere) where the law requires it."),
 sec("7. Bookings and requests", "Reply to booking requests within 24 hours. Keep your calendar up to date so guests can't book times you can't host. Have the home clean and ready at the start of every slot."),
 sec("8. If you cancel", "Cancelling a confirmed booking gives the guest a full refund. Repeated cancellations may lower your listing's ranking, and we may suspend hosts who cancel often without good reason."),
 sec("9. Safety and conduct", "Treat all guests fairly. You may not refuse or treat guests differently based on religion, caste, gender, disability or similar grounds, other than as the law permits. Keep guest data private and use it only for the booking."),
 sec("10. Damage", "There is no security deposit at launch. If a guest damages your home, report it with photos within 24 hours of the slot ending and we will help you claim the cost from the guest."),
 sec("11. Ending this agreement", "You can unlist your home at any time; confirmed bookings must still be honoured. We may suspend or remove listings that break these terms."),
 sec("12. Contact", f"{MAIL} · {TEL}. The company's address is in <a href=\"/terms.html#company\">our terms</a>."),
])

CONTACT = ("Contact us", f"Get help with a booking, hosting or your account. Email {C['email']} and we reply within 24 hours.", [
 sec("Support", ul(*[x for x in [f"Email: <a href=\"mailto:{C['email']}\">{C['email']}</a>", f"Phone: {TEL}", "In the app: Messages → Contact support"] if x]), "We reply within 24 hours, faster for bookings happening today."),
 sec("Company", f"SkipNight is run by {C['company']}. The address and company number are in <a href=\"/terms.html#company\">our terms</a>.", "SkipNight is an online booking service for private homes by the hour. See <a href=\"/pricing.html\">prices and fees</a>, the <a href=\"/refunds.html\">refund policy</a> and the <a href=\"/terms.html\">terms</a>."),
 sec("Grievance Officer", f"{C['person']} · <a href=\"mailto:{C['grievance_email']}\">{C['grievance_email']}</a> · {TEL}. We acknowledge complaints within 24 hours and resolve them within 30 days."),
])
ABOUT = ("About SkipNight", "SkipNight is a booking site from India for private homes by the hour.", [
 sec("What you can do here", "Rent a whole farmhouse, villa or apartment for 3, 6 or 12 hours instead of a full night. You choose the start time, pay a small part online and pay the host the rest when you arrive.",
   "A pool day, a birthday or a photo shoot doesn't need a night's stay, and many homes stand empty during the day. SkipNight brings the two together."),
 sec("The facts in one place", "<table><tbody>"+"".join(f"<tr><th>{k}</th><td>{v}</td></tr>" for k,v in [
   ("What you book","A whole private home, just for your group"),("For how long","3, 6 or 12 hours, starting when you want while the home is open"),
   ("What guests pay","The host's price plus an 8% service fee. No deposit"),("When you pay","About 20% online to confirm, the rest to the host when you arrive, by cash or UPI"),
   ("If plans change","Free cancellation up to 24 hours before the start"),("ID","Hosts are checked before their home goes live. Guests verify a government ID before check-in. IDs from any country work"),
   ("Couples","Welcome, married or not"),("Age","18 or older"),("What hosts pay","Nothing to list. SkipNight keeps 12% of each booking")])+"</tbody></table>"),
 sec("Where homes are open", "SkipNight is new and opens one city at a time. <a href=\"/hourly-stays/\">See the cities and how many homes are open in each</a>."),
 sec("Who runs it", f"SkipNight is run by {C['company']}. The address and company number are in <a href=\"/terms.html#company\">our terms</a>. The homes belong to independent hosts, who set their own prices, hours and house rules."),
 sec("Talk to us", f"Write to <a href=\"mailto:{C['email']}\">{C['email']}</a>, or read <a href=\"/how-it-works.html\">how booking works</a> and <a href=\"/host.html\">how hosting works</a>."),
])
PRICING = ("Prices and fees", "What a private home by the hour costs on SkipNight, in Indian rupees. You see the full price before you pay.", [
 sec("Homes and prices right now", "<div id=\"live\"><p>Every home shows its own price for 3, 6 and 12 hours. <a href=\"/\">See the homes</a>.</p></div>"),
 sec("What guests pay", ul("The host's price for 3, 6 or 12 hours", "SkipNight's service fee: 8% of that price", "Extras, only if you add them"), "There's no deposit and no cleaning fee."),
 sec("Example: a home at ₹2,999 for 3 hours", "<table><tbody>"+row("Price for 3 hours","₹2,999")+row("Service fee, 8%","₹240")+row("Total","<b>₹3,239</b>")+row("You pay online to confirm","₹600")+row("You pay the host when you arrive","₹2,639")+"</tbody></table>"),
 sec("Why there are two payments", "The part you pay online is SkipNight's own fee, and it confirms your booking. The rest belongs to the host, so you pay them directly when you arrive, by cash or UPI. SkipNight never holds the host's money."),
 sec("How to pay online", "By UPI, debit card, credit card or net banking, through a licensed payment company. SkipNight never sees your card number or UPI PIN."),
 sec("What you get, and when", "Nothing is shipped. Your confirmed booking shows up in Trips right after you pay, and we email you the details."),
 sec("If plans change", "Cancel up to 24 hours before the start and you get back everything you paid online. Refunds go back the way you paid, usually within 5 to 7 working days. Read the full <a href=\"/refunds.html\">cancellation and refund policy</a>."),
 sec("First hour free", "Some homes give you the first hour free. You see the badge on the home. <a href=\"/terms.html#first-hour\">T&amp;C apply</a>."),
 sec("What hosts pay", "Listing a home is free. SkipNight keeps 12% of the price of each booking. For the example above, the host gets ₹2,639, straight from the guest. <span id=\"own\"></span> <a href=\"/host.html\">Become a host</a>."),
])
PAGES = {"about":ABOUT, "pricing":PRICING, "terms":TERMS, "privacy":PRIVACY, "refunds":REFUNDS, "host-agreement":HOST, "contact":CONTACT}
