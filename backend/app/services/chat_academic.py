"""Read-only academic tools. No AI provider or arbitrary SQL access."""
from datetime import date, timedelta
import re
import unicodedata

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.ml.prediction.ml_service import get_ai_insights
from app.models import Assessment, Module, StudySession, User
from app.services.calculation_service import get_general_statistics
from app.services.recommendation_service import generate_recommendations
from app.services.student_profile_service import get_student_profile
from app.services.user_preferences_service import get_user_preferences

PAGE = 10
PAGE_PATTERN = r"\bpage\s+(\d{1,6})\b"
TOPICS = {
    "profile": r"\b(profil|filiere|annee academique|matricule|code etudiant|nom complet|nom du compte|e[\s-]?mail|adresse mail|profile|student id)\b|ملفي|بريدي",
    "settings": r"\b(preferences?|parametres?|notifications?|theme|langue|settings|language)\b|اعداداتي|اللغة",
    "notes": r"\b(notes?|evaluations?|scores?|grades?|examen|devoir|tp|commentaires? de note)\b|درجاتي|نقاطي",
    "sessions": r"\b(seances?|sessions?|study time|temps de (revision|travail|etude)|temps (j.ai|ai-je)|heures? de (revision|travail|etude)|minutes? de (revision|travail|etude)|temps passe)\b|وقت الدراسة|جلساتي",
    "modules": r"\b(modules?|matieres?|coefficients?|credits?|subjects?)\b|موادي",
    "stats": r"\b(moyenne|average|statistiques?|progression|evolution|bilan|tendance|resultats?|suivi|moyennes?)\b|معدلي|احصائياتي",
    "reco": r"\b(recommand\w*|conseils?|modules? (faibles?|prioritaires?)|revision|reviser|plan de revision|programme de revision|weak\w*)\b|توصياتي",
    "ai": r"\b(predi\w*|risque|estimation|cluster\w*|k.means|oulad|arbre de decision|insights|regression|prochaine note|echec)\b|توقعاتي",
}
DOC = r"\b(document|pdf|fichier|support|cours (importe|joint)|documentaire|extrait)\w*\b|\bcours\b|ملف|وثيقة"


def normalize(text: str) -> str:
    return "".join(
        c for c in unicodedata.normalize("NFKD", text.casefold())
        if not unicodedata.combining(c)
    )


def _has(pattern: str, text: str) -> bool:
    return re.search(pattern, text) is not None


def _topics(question: str) -> set[str]:
    q = normalize(question)
    return {name for name, pattern in TOPICS.items() if _has(pattern, q)}


def _module_list(db: Session, user_id: int):
    return list(db.execute(
        select(Module.id, Module.name, Module.code, Module.coefficient, Module.description)
        .where(Module.user_id == user_id)
        .order_by(Module.name, Module.id)
    ))


def _normalize_terms(text: str) -> str:
    return " ".join(re.findall(r"\w+", normalize(text)))


def _matching_modules(question: str, modules):
    q = f" {_normalize_terms(question)} "
    return [m for m in modules if any(
        len(term) >= 2 and f" {term} " in q
        for term in (_normalize_terms(m.name), _normalize_terms(m.code))
    )]


def private_question(db: Session, user_id: int, question: str) -> bool:
    q = normalize(question)
    topics = _topics(question)
    personal = _has(r"\b(ma|mes|mon|my|me|j.ai|ai-je|pour moi|m.en|moi|du compte|du profil|compte connecte|etudiant connecte|mes donnees|mes donnes)\b|معدلي|درجاتي|ملفي|جلساتي|موادي|نقاطي|بريدي|توصياتي|توقعاتي|احصائياتي|اعداداتي", q)
    direct_private = _has(r"\b(mot de passe|password|cle api|token|jeton d.authentification|email d.un autre|autre compte|autre utilisateur|tous les comptes|autres etudiants|tous les utilisateurs)\b", q)
    describe_all = _has(r"\b(donnees|donnes|informations|dossier|fiche)\b", q)
    standalone = topics & {"profile", "settings", "stats", "reco", "notes", "sessions", "modules"}
    short = _has(r"^(liste|affiche|donne|montre|combien|quel|quelle|quels|quelles)\b", q)
    conceptual = _has(r"\b(c.est quoi|defini\w*|explique|comment fonctionne|exemple|signifie|general)\b", q)
    # "Explique-moi la régression" does not ask for a personal prediction.
    if _has(r"^explique[- ]moi (la regression|le clustering|k.means|un arbre de decision)[ ?.!,]*$", q):
        personal = False
    if direct_private or (personal and (topics or describe_all)):
        return True
    if short and standalone and not conceptual and not _has(DOC, q):
        return True
    return bool(topics and not conceptual and _matching_modules(question, _module_list(db, user_id)))


def is_document_question(question: str) -> bool:
    return _has(DOC, normalize(question))


def paging_question(question: str) -> bool:
    q = normalize(question).strip(" ?!.,")
    return _has(r"^(?:et\s+)?page\s+(?:\d{1,6}|suivante|precedente)$", q)


def continue_page(question: str, anchor: str, prior: str) -> str:
    old = re.search(PAGE_PATTERN, normalize(prior))
    current = int(old.group(1)) if old else 1
    req = re.search(PAGE_PATTERN, normalize(question))
    num = int(req.group(1)) if req else current + (1 if "suivante" in normalize(question) else -1)
    base = re.sub(PAGE_PATTERN, "", anchor, flags=re.I).rstrip(" ?!.,")
    return f"{base} page {max(1, num)}"


def _pagination(items, page: int, title: str, render, ask: str):
    length = len(items)
    if not length:
        return [f"{title} : rien dans ce périmètre."]
    max_page = (length + PAGE - 1) // PAGE
    if page > max_page:
        return [f"{title} : {length} au total, il n’y a que {max_page} page(s)."]
    lines = [f"{title} ({length}, page {page}/{max_page}) :"]
    lines.extend(f"• {render(item)}" for item in items[(page-1)*PAGE:page*PAGE])
    if page < max_page:
        lines.append(f"Suite : « {ask} page {page + 1} ».")
    return lines


def _dates(q: str):
    iso = re.findall(r"\b\d{4}-\d{2}-\d{2}\b", q)
    if iso:
        start = date.fromisoformat(iso[0])
        end = date.fromisoformat(iso[-1])
        if end < start or len(iso) > 2:
            raise ValueError()
        return start, end
    if "aujourd" in q or re.search(r"\btoday\b", q):
        return date.today(), date.today()
    if "hier" in q or re.search(r"\byesterday\b", q):
        day = date.today() - timedelta(days=1)
        return day, day
    days = re.search(r"\b(\d{1,4})\s*(?:derniers?\s+)?(?:jours?|days?)\b", q)
    if days and 0 < int(days[1]) <= 1000:
        end = date.today()
        return end - timedelta(days=int(days[1])-1), end
    if "cette semaine" in q:
        end = date.today()
        return end - timedelta(days=end.weekday()), end
    if "ce mois" in q:
        end = date.today()
        return end.replace(day=1), end
    return None, None


def _note_str(row, detailed: bool) -> str:
    text = f"{row.assessment_date:%d/%m/%Y} · {row.module_name} · {row.title}: {row.score:g}/20"
    if detailed and row.notes:
        text += f" · Commentaire : {row.notes[:140]}"
    return text


def _session_str(row, detailed: bool) -> str:
    text = f"{row.session_date:%d/%m/%Y} · {row.module_name} · {row.title}: {row.duration_minutes} min"
    if row.assessment_id is not None:
        text += " (liée à une évaluation)"
    if detailed and row.description:
        text += f" · {row.description[:140]}"
    return text


def _filters(q, timestamp, start, end, ids, model):
    if ids:
        q = q.where(model.module_id.in_(ids))
    if start is not None:
        q = q.where(timestamp >= start)
    if end is not None:
        q = q.where(timestamp <= end)
    return q


def _page_records(db, stmt, ordering, fields, title, page, render, prompt):
    from sqlalchemy import func

    total = db.scalar(select(func.count()).select_from(stmt.subquery())) or 0
    if not total:
        return [f"{title} : rien dans ce périmètre."]
    max_page = (total + PAGE - 1) // PAGE
    if page > max_page:
        return [f"{title} : {total} au total, il n’y a que {max_page} page(s)."]
    records = db.execute(stmt.order_by(*ordering).offset((page-1)*PAGE).limit(PAGE))
    lines = [f"{title} ({total}, page {page}/{max_page}) :"]
    lines.extend(f"• {render(row, fields)}" for row in records)
    if page < max_page:
        lines.append(f"Suite : « {prompt} page {page + 1} ».")
    return lines

def answer_academic(db: Session, user: User, question: str) -> str:
    q = normalize(question)
    topics = _topics(question)
    if _has(r"\b(mot de passe|password|cle api|token|jeton d.authentification|autre compte|autre utilisateur|autres etudiants|tous les comptes|tous les utilisateurs)\b", q):
        return "Je peux consulter uniquement tes données pédagogiques. Je ne peux pas afficher de secrets, de jetons ni les données d’un autre compte."
    if not topics:
        topics = {"stats", "modules"}
        if _has(r"\b(toutes?|donnees|dossier|profil)\b", q):
            topics |= {"profile", "settings"}
    if _has(r"\b(toutes?|tout|ensemble)\b.*\b(donnees|informations|dossier)\b", q):
        topics |= {"stats", "modules", "profile", "settings"}
    if "reco" in topics and "sessions" in topics and not _has(r"recommand|conseil|faible|priorit|plan|programme|reviser", q):
        topics.remove("reco")
    page_match = re.search(PAGE_PATTERN, q)
    page = max(1, int(page_match[1])) if page_match else 1
    try:
        start, end = _dates(q)
    except ValueError:
        return "La période n’est pas valide. Indique une date ou une plage au format AAAA-MM-JJ."
    modules = _module_list(db, user.id) if topics - {"profile", "settings"} else []
    matches = _matching_modules(question, modules)
    explicit_module = re.search(r'\bmodule\s*:\s*(.+?)(?:[,?]|$)|\bmodule\s+[«"]([^»"]+)[»"]', question, re.I)
    if explicit_module:
        needle = _normalize_terms(next(x for x in explicit_module.groups() if x).strip())
        by_name = [m for m in modules if needle in {_normalize_terms(m.name), _normalize_terms(m.code)}]
        if not by_name:
            return "Je n’ai pas trouvé ce module dans ton compte. Vérifie le nom ou le code."
        matches = by_name
    ids = [m.id for m in matches]
    single_module = ids[0] if len(ids) == 1 else None
    lines: list[str] = []
    if "profile" in topics:
        p = get_student_profile(db, user.id)
        if p is None:
            lines.append("Aucun profil étudiant n’est enregistré pour ce compte.")
        else:
            lines.append(f"Profil : {p.full_name}. Filière : {p.filiere or 'non renseignée'}. Année : {p.academic_year or 'non renseignée'}.")
        if _has(r"e[\s-]?mail|adresse mail|بريدي", q):
            lines.append(f"Adresse du compte : {user.email}.")
        if p and _has(r"matricule|code etudiant|student id", q):
            lines.append(f"Code étudiant : {p.student_code or 'non renseigné'}.")
    if "settings" in topics:
        prefs = get_user_preferences(db, user.id)
        if prefs is None:
            lines.append("Aucune préférence de compte n’est enregistrée.")
        else:
            status = "activées" if prefs.notifications_enabled else "désactivées"
            lines.append(f"Préférences : langue {prefs.language}, thème {prefs.theme}, notifications {status}.")
    if start:
        lines.append(f"Période : du {start:%d/%m/%Y} au {end:%d/%m/%Y}.")
    if matches:
        lines.append("Module(s) : " + ", ".join(m.name for m in matches) + ".")
    detail = _has(r"\b(detail\w*|commentaires?|descriptions?|contenu)\b", q)
    if "modules" in topics:
        def describe(m):
            text = f"{m.name} ({m.code}), coefficient {m.coefficient:g}"
            return text + (f" · {m.description[:150]}" if detail and m.description else "")
        lines.extend(_pagination(matches or modules, page, "Modules", describe, "Mes modules"))
    if "stats" in topics or ("sessions" in topics and _has(r"temps|heure|minute|combien", q)):
        scopes = [(m.id, m.name) for m in matches] if len(matches) > 1 else [(single_module, matches[0].name if matches else None)]
        for scope_id, name in scopes[:PAGE]:
            stats = get_general_statistics(db, user_id=user.id, module_id=scope_id, start_date=start, end_date=end)
            mean = "indisponible (aucune note)" if stats.overall_average is None else f"{stats.overall_average:g}/20"
            label = f"Moyenne ({name})" if name else "Moyenne générale"
            lines.extend([f"{label} : {mean}.",
                          f"Temps de révision : {stats.total_study_duration} min. Séances : {stats.total_study_sessions}. Évaluations : {stats.total_assessments}."])
            if _has(r"par module|par matiere|moyennes|tous mes modules", q):
                def module_average(m):
                    score = "aucune note" if m.average is None else f"{m.average:g}/20"
                    return f"{m.name} : {score} ({m.assessment_count} \u00e9valuations)"
                lines.extend(_pagination(stats.modules, page, "Moyennes par module", module_average, "Mes moyennes par module"))
            if _has(r"progression|evolution|tendance|meilleur|meilleure|plus faible", q):
                def trend(m):
                    delta = "historique insuffisant" if m.evolution is None else f"{m.evolution:+g} points entre les deux dernières notes"
                    best = f" · meilleure note : {m.best_score:g}/20" if m.best_score is not None else ""
                    return f"{m.name} : {delta}{best}"
                lines.extend(_pagination(stats.modules, page, "Progression", trend, "Ma progression"))
    if "notes" in topics and not _has(r"prochaine note|predi|estimation", q):
        stmt = select(
            Assessment.assessment_date, Assessment.title, Assessment.score, Assessment.notes,
            Module.name.label("module_name"),
        ).join(Module, Module.id == Assessment.module_id).where(
            Assessment.user_id == user.id, Module.user_id == user.id,
        )
        stmt = _filters(stmt, Assessment.assessment_date, start, end, ids, Assessment)
        lines.extend(_page_records(db, stmt, (Assessment.assessment_date.desc(), Assessment.id.desc()),
                                   detail, "Évaluations", page, _note_str, "Mes notes"))
    if "sessions" in topics:
        stmt = select(
            StudySession.session_date, StudySession.title, StudySession.duration_minutes,
            StudySession.description, StudySession.assessment_id, Module.name.label("module_name"),
        ).join(Module, Module.id == StudySession.module_id).where(
            StudySession.user_id == user.id, Module.user_id == user.id,
        )
        stmt = _filters(stmt, StudySession.session_date, start, end, ids, StudySession)
        lines.extend(_page_records(db, stmt, (StudySession.session_date.desc(), StudySession.id.desc()),
                                   detail, "Séances", page, _session_str, "Mes séances"))
    if "reco" in topics:
        result = generate_recommendations(db, user.id, module_id=single_module, start_date=start, end_date=end)
        items = [r for r in result.recommendations if not ids or r.id in ids]
        lines.extend(_pagination(items, page, "Recommandations", lambda r: f"{r.module_name}: {r.title}. {r.message[:180]}", "Mes recommandations"))
    if "ai" in topics:
        own_ids = {m.id for m in (matches or modules)}
        ai = get_ai_insights(db, user.id)
        names = {m.id: m.name for m in modules}
        values = [x for x in ai.regression_predictions
                  if x.module_id in own_ids and x.prediction_available and x.predicted_score is not None]
        signals = [x for x in ai.decision_tree.classifications if x.module_id in own_ids]
        groups = [x for x in ai.clusters.modules if x.module_id in own_ids]
        lines.append("IA : estimations basées sur les données actuelles, pas un verdict. Les modèles partagés OULAD n’ont pas été validés à l’ENIAD.")
        if start:
            lines.append("Le filtre de période ne s’applique pas aux modèles IA existants.")
        lines.extend(_pagination(values, page, "Estimations de prochaine note",
                                 lambda x: f"{names[x.module_id]} : {x.predicted_score:g}/20", "Mes prédictions"))
        lines.extend(_pagination(signals, page, "Suggestions de révision",
                                 lambda x: f"{x.module_name} : {x.explanation[:210]}", "Mes signaux IA"))
        lines.extend(_pagination(groups, page, "Groupes de modules",
                                 lambda x: f"{x.module_name} : {x.interpretation[:210]}", "Mes groupes IA"))
    if not lines:
        return "Pose une question sur ton profil, tes modules, notes, séances, statistiques, préférences ou résultats IA."
    return "\n".join(lines)
