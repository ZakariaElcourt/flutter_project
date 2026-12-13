"""Conversation intent and bounded, same-context memory."""
import re

from app.services.chat_academic import is_document_question, normalize
from app.services.chat_documents import terms


def follow_up(question):
    q = normalize(question).strip(" .!?؟")
    return bool(re.fullmatch(
        r"(?:s.il te plait[ ,]+)?(?:explique (?:davantage|plus|encore)|developpe|continue|"
        r"(?:donne[- ]moi )?un exemple|resume (?:ca|cela|ta reponse)|pourquoi|"
        r"(?:traduis|simplifie|reformule)(?: (?:ca|ta reponse|ton explication))?(?: en .+)?|"
        r"why|explain more|give me an example|summarize (?:that|it)|simplify(?: your answer)?|"
        r"translate (?:that|your answer)(?: into .+)?|لماذا|وضح اكثر|اشرح اكثر|اعطني مثالا|لخص ذلك|ترجم اجابتك)", q))


def document_request(question):
    q = normalize(question)
    return is_document_question(q) or bool(re.search(
        r"\b(chapitre|chapter|fichiers?|file|attachment|uploaded|slides?|passages?|"
        r"piece jointe|ce texte|le texte|this text|the text|page \d+)\b|الفصل|مستند|النص", q))


def global_summary(question):
    q = normalize(question).strip(" .!?؟")
    return bool(re.search(r"\b(resum\w*|summari[sz]e|summary|synthese)\b|لخص|تلخيص", q)
                and not re.search(r"\b(chapitre|chapter|page|section)\b|الفصل", q)
                and (document_request(q) or q in {"resume", "summarize", "لخص"}))


def context(question, requested, private, recent):
    last = recent[-1]["mode"] if recent else None
    follow = follow_up(question) and last is not None
    doc = document_request(question) or global_summary(question)
    # A private request always stays local, even with the general provider selected.
    if private or requested == "student":
        mode = "hybrid" if requested in {"hybrid", "document"} or (requested == "auto" and doc) else "student"
    elif requested != "auto":
        mode = requested
    elif follow:
        mode = last
    elif doc:
        mode = "document"
    else:
        mode = "general"
    # Never use a distant turn across an intervening context switch.
    history = []
    for row in reversed(recent):
        if row["mode"] != mode:
            break
        history.insert(0, row)
    anchor = next((r["content"] for r in reversed(history)
                   if r["role"] == "user" and not follow_up(r["content"])), None)
    return mode, history, anchor if follow else None


def missing_document(question, attached):
    if re.search(r"[\u0600-\u06ff]", question):
        return ("لم أجد هذه المعلومة في الملفات المرفقة. هل يمكنك تحديد الفصل أو المصطلح؟" if attached
                else "لا يوجد مستند في هذه المحادثة. أرفق ملفا أولا.")
    if re.search(r"\b(what|which|where|how|does|according|file|summarize|the|chapter|uploaded)\b", question, re.I):
        return ("I couldn't find that information in the attached documents. Which term or chapter should I check?"
                if attached else "No document is attached to this conversation. Please upload a file first.")
    return ("Je ne trouve pas cette information dans les documents importés. "
            "Peux-tu préciser le terme ou le chapitre ?" if attached else
            "Aucun document dans cette conversation. Importe un fichier pour que je puisse le consulter.")


def implicit_match(question, passages):
    """A file alone is not an intent. Require all key terms for implicit lookup."""
    wanted = terms(question)
    return bool(wanted and passages and wanted <= terms(passages[0]["excerpt"]))
