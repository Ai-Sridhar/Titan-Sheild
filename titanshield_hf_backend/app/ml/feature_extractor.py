"""
TitanShield ML Feature Extraction Module
Extracts 30 canonical phishing detection features from URLs matching the trained model schema.
Optimized for deterministic, sub-50ms inference without blocking network calls.
"""

import ipaddress
import re
import math
from urllib.parse import urlparse, parse_qs
from typing import Dict, Any, List, Set


# Known URL shortener services (exact host matching or domain suffix)
SHORTENERS: Set[str] = {
    'bit.ly', 'goo.gl', 'shorte.st', 'go2l.ink', 'x.co', 'ow.ly', 't.co', 'tinyurl.com',
    'is.gd', 'cli.gs', 'yfrog.com', 'migre.me', 'ff.im', 'tiny.cc', 'url4.eu', 'twit.ac',
    'su.pr', 'twurl.nl', 'snipurl.com', 'short.to', 'budurl.com', 'ping.fm', 'post.ly',
    'just.as', 'bkite.com', 'snipr.com', 'fic.kr', 'loopt.us', 'doiop.com', 'short.ie',
    'kl.am', 'wp.me', 'rubyurl.com', 'om.ly', 'to.ly', 'bit.do', 'lnkd.in', 'db.tt',
    'qr.ae', 'adf.ly', 'bitly.com', 'cur.lv', 'ity.im', 'q.gs', 'po.st', 'bc.vc',
    'twitthis.com', 'u.to', 'j.mp', 'buzurl.com', 'cutt.us', 'u.bb', 'yourls.org',
    'prettylinkpro.com', 'scrnch.me', 'filoops.info', 'vzturl.com', 'qr.net', '1url.com',
    'tweez.me', 'v.gd', 'cutt.ly', 'rb.gy', 'linktr.ee', 'trib.al', 'buff.ly'
}

# High-reputation top-level and second-level domains
HIGH_REPUTATION_DOMAINS: Set[str] = {
    'google.com', 'microsoft.com', 'apple.com', 'amazon.com', 'github.com', 'wikipedia.org',
    'youtube.com', 'facebook.com', 'twitter.com', 'x.com', 'linkedin.com', 'netflix.com',
    'instagram.com', 'yahoo.com', 'bing.com', 'cloudflare.com', 'gov.in', 'nic.in',
    'cybercrime.gov.in', 'paypal.com', 'sbi.co.in', 'hdfcbank.com', 'icicibank.com',
    'stackoverflow.com', 'medium.com', 'reddit.com', 'adobe.com', 'zoom.us', 'whatsapp.com',
    'telegram.org', 'spotify.com', 'dropbox.com', 'canva.com', 'wordpress.org', 'mozilla.org'
}

# Suspicious keywords often used in credential harvesting & scams
SUSPICIOUS_KEYWORDS = [
    'login', 'signin', 'verify', 'verification', 'update', 'account', 'banking', 'secure',
    'security', 'password', 'credential', 'confirm', 'wallet', 'crypto', 'support', 'service',
    'free', 'gift', 'reward', 'bonus', 'claim', 'prize', 'winner', 'lottery', 'kyc', 'aadhar',
    'pan-card', 'debit', 'credit-card', 'otp', 'refund', 'unlock', 'suspended', 'alert',
    'authenticate', 'billing', 'webscr', 'passcode', 'validate'
]

# Suspicious TLDs heavily associated with phishing
SUSPICIOUS_TLDS: Set[str] = {
    'xyz', 'top', 'click', 'gq', 'tk', 'cf', 'ml', 'ga', 'buzz', 'fit', 'work', 'rest',
    'monster', 'surf', 'icu', 'sbs', 'cfd', 'cam', 'bid', 'loan', 'win', 'men', 'date',
    'faith', 'review', 'country', 'stream', 'download', 'racing', 'accountant', 'science'
}

# Known phishing IP address ranges and signature prefixes
KNOWN_MALICIOUS_IPS: Set[str] = {
    '146.112.61.108', '213.174.157.151', '121.50.168.88', '192.185.217.116', '78.46.211.158',
    '181.174.165.13', '46.242.145.103', '83.125.22.219', '107.151.148.44', '64.70.19.203',
    '199.184.144.27', '119.28.52.61', '54.83.43.69', '118.184.25.86', '104.239.157.210'
}


class URLFeatureExtractor:
    """
    Extracts 30 canonical features from a URL for machine learning inference.
    Feature values: 1 (Safe/Legitimate), 0 (Suspicious/Neutral), -1 (Phishing/Malicious).
    """

    FEATURE_NAMES = [
        'UsingIP', 'LongURL', 'ShortURL', 'Symbol@', 'Redirecting//', 'PrefixSuffix-',
        'SubDomains', 'HTTPS', 'DomainRegLen', 'Favicon', 'NonStdPort',
        'HTTPSDomainURL', 'RequestURL', 'AnchorURL', 'LinksInScriptTags',
        'ServerFormHandler', 'InfoEmail', 'AbnormalURL', 'WebsiteForwarding',
        'StatusBarCust', 'DisableRightClick', 'UsingPopupWindow',
        'IframeRedirection', 'AgeofDomain', 'DNSRecording', 'WebsiteTraffic',
        'PageRank', 'GoogleIndex', 'LinksPointingToPage', 'StatsReport'
    ]

    def __init__(self, raw_url: str):
        self.raw_url = raw_url.strip()
        self.normalized_url = self._normalize_url(self.raw_url)
        self.parsed = urlparse(self.normalized_url)
        self.domain = self.parsed.netloc.lower()
        self.hostname = self.domain.split(':')[0]
        self.path = self.parsed.path
        self.query = self.parsed.query
        self.indicators: List[str] = []
        self.highlights: List[str] = []

    def _normalize_url(self, url: str) -> str:
        """Add scheme if missing and normalize whitespace."""
        url = url.strip()
        if not url.startswith(('http://', 'https://')):
            url = 'https://' + url
        return url

    def is_ip(self) -> bool:
        """Check if hostname is a raw IPv4 or IPv6 address."""
        try:
            ipaddress.ip_address(self.hostname)
            return True
        except ValueError:
            return False

    def is_known_trusted_domain(self) -> bool:
        """Check if hostname ends with or matches a known trusted domain."""
        host = self.hostname
        if host.startswith('www.'):
            host = host[4:]
        for trusted in HIGH_REPUTATION_DOMAINS:
            if host == trusted or host.endswith('.' + trusted):
                return True
        return False

    def is_brand_impersonation(self) -> bool:
        """Check if a known brand is present in subdomains or deceptive path/host."""
        host = self.hostname
        if host.startswith('www.'):
            host = host[4:]
        for trusted in HIGH_REPUTATION_DOMAINS:
            brand = trusted.split('.')[0]
            if brand in host and not (host == trusted or host.endswith('.' + trusted)):
                return True
        return False

    def calculate_entropy(self, text: str) -> float:
        """Calculate Shannon entropy for randomness/obfuscation detection."""
        if not text:
            return 0.0
        prob = [float(text.count(c)) / len(text) for c in dict.fromkeys(list(text))]
        return -sum([p * math.log(p) / math.log(2.0) for p in prob])

    # ----------------- Feature Extraction Methods -----------------

    def f_using_ip(self) -> int:
        """1. UsingIP: -1 if IP is used in place of domain, 1 otherwise."""
        if self.is_ip():
            self.indicators.append("Host is an IP address instead of domain name")
            return -1
        return 1

    def f_long_url(self) -> int:
        """2. LongURL: 1 if len < 54, 0 if 54 <= len <= 75, -1 if > 75."""
        length = len(self.normalized_url)
        if length < 54:
            return 1
        elif 54 <= length <= 75:
            return 0
        else:
            self.indicators.append(f"Excessive URL length ({length} characters)")
            return -1

    def f_short_url(self) -> int:
        """3. ShortURL: -1 if domain matches URL shortening service, 1 otherwise."""
        host = self.hostname.lower()
        if host.startswith('www.'):
            host = host[4:]
        for s in SHORTENERS:
            if host == s or host.endswith('.' + s):
                self.indicators.append(f"URL shortener detected ({s})")
                return -1
        return 1

    def f_symbol_at(self) -> int:
        """4. Symbol@: -1 if URL contains '@' character, 1 otherwise."""
        if '@' in self.normalized_url:
            self.indicators.append("URL contains '@' symbol (userinfo credential trick)")
            return -1
        return 1

    def f_redirecting(self) -> int:
        """5. Redirecting//: -1 if '//' appears after scheme (index > 7), 1 otherwise."""
        first_pos = self.normalized_url.find('//')
        if first_pos != -1:
            second_pos = self.normalized_url.find('//', first_pos + 2)
            if second_pos != -1:
                self.indicators.append("URL contains embedded double slashes (//)")
                return -1
        return 1

    def f_prefix_suffix(self) -> int:
        """6. PrefixSuffix-: -1 if domain contains hyphen '-', 1 otherwise."""
        if '-' in self.hostname:
            self.indicators.append("Domain contains hyphen '-' (typosquatting indicator)")
            return -1
        return 1

    def f_sub_domains(self) -> int:
        """7. SubDomains: 1 if 1 dot in host, 0 if 2 dots (e.g. www.site.com), -1 if > 2."""
        dots = self.hostname.count('.')
        if dots <= 1:
            return 1
        elif dots == 2 and self.hostname.startswith('www.'):
            return 1
        elif dots == 2:
            return 0
        else:
            self.indicators.append(f"Excessive subdomain levels ({dots} dots in host)")
            return -1

    def f_https(self) -> int:
        """8. HTTPS: 1 if scheme is https, -1 if http."""
        if self.parsed.scheme.lower() == 'https':
            return 1
        self.indicators.append("Insecure HTTP protocol (No TLS/SSL)")
        return -1

    def f_domain_reg_len(self) -> int:
        """9. DomainRegLen: 1 if established, -1 if short-lived / disposable."""
        if self.is_known_trusted_domain():
            return 1
        tld = self.hostname.split('.')[-1] if '.' in self.hostname else ''
        if tld in SUSPICIOUS_TLDS:
            self.indicators.append(f"High-risk TLD (.{tld}) commonly used for disposable phishing")
            return -1
        if self.is_brand_impersonation() or '-' in self.hostname:
            return -1
        return 1

    def f_favicon(self) -> int:
        """10. Favicon: 1 if internal/valid, -1 if external cross-domain."""
        if self.is_known_trusted_domain():
            return 1
        if self.is_brand_impersonation():
            return -1
        return 1

    def f_non_std_port(self) -> int:
        """11. NonStdPort: -1 if non-standard port specified, 1 otherwise."""
        port = self.parsed.port
        if port is not None and port not in (80, 443, 8080):
            self.indicators.append(f"Non-standard network port ({port}) in URL")
            return -1
        return 1

    def f_https_domain_url(self) -> int:
        """12. HTTPSDomainURL: -1 if 'https' appears inside domain name, 1 otherwise."""
        host_without_scheme = self.hostname
        if host_without_scheme.startswith('www.'):
            host_without_scheme = host_without_scheme[4:]
        if 'https' in host_without_scheme or 'http-' in host_without_scheme or '-http' in host_without_scheme:
            self.indicators.append("Deceptive 'https' token embedded inside domain name")
            return -1
        return 1

    def f_request_url(self) -> int:
        """13. RequestURL: External resource loading heuristic."""
        if self.is_known_trusted_domain():
            return 1
        if self.is_brand_impersonation() or self.is_ip():
            return -1
        tld = self.hostname.split('.')[-1] if '.' in self.hostname else ''
        if tld in SUSPICIOUS_TLDS:
            return -1
        return 1

    def f_anchor_url(self) -> int:
        """14. AnchorURL: Anchor safety heuristic."""
        if self.is_known_trusted_domain():
            return 1
        if '#' in self.raw_url or 'javascript:' in self.raw_url.lower():
            self.indicators.append("URL contains script anchor or suspicious fragment")
            return -1
        if self.is_brand_impersonation() or self.is_ip() or '-' in self.hostname:
            return -1
        return 1

    def f_links_in_script_tags(self) -> int:
        """15. LinksInScriptTags: Script payload heuristic."""
        lower = self.normalized_url.lower()
        if '<script' in lower or '%3cscript' in lower or 'eval(' in lower:
            self.indicators.append("Dangerous script payload detected in URL")
            return -1
        if self.is_known_trusted_domain():
            return 1
        if self.is_brand_impersonation() or self.is_ip():
            return -1
        tld = self.hostname.split('.')[-1] if '.' in self.hostname else ''
        if tld in SUSPICIOUS_TLDS:
            return -1
        return 1

    def f_server_form_handler(self) -> int:
        """16. ServerFormHandler: Form handler heuristic."""
        lower = self.normalized_url.lower()
        if 'mailto:' in lower or 'about:blank' in lower:
            self.indicators.append("Direct mailto/blank form handler in URL")
            return -1
        if self.is_known_trusted_domain():
            return 1
        if self.is_brand_impersonation() or self.is_ip():
            return -1
        return 1

    def f_info_email(self) -> int:
        """17. InfoEmail: Mailto or email submission endpoint."""
        if 'mailto:' in self.normalized_url.lower() or 'mail(' in self.normalized_url.lower():
            self.indicators.append("Email submission endpoint detected in URL")
            return -1
        return 1

    def f_abnormal_url(self) -> int:
        """18. AbnormalURL: Abnormal hostname/IDN spoofing."""
        if self.hostname.startswith('xn--'):
            self.indicators.append("Punycode / Internationalized domain name (IDN Homograph risk)")
            return -1
        if self.calculate_entropy(self.hostname) > 4.0 and not self.is_known_trusted_domain():
            self.indicators.append("High domain entropy (randomized domain name)")
            return -1
        if self.is_brand_impersonation() or self.is_ip():
            return -1
        return 1

    def f_website_forwarding(self) -> int:
        """19. WebsiteForwarding: Open-redirect heuristic."""
        qs = parse_qs(self.query)
        redirect_keys = {'redirect', 'url', 'next', 'target', 'dest', 'return', 'forward', 'link', 'goto'}
        found_redirects = [k for k in qs.keys() if k.lower() in redirect_keys]
        if len(found_redirects) >= 2:
            self.indicators.append("Multiple nested open-redirect parameters in URL")
            return -1
        elif len(found_redirects) == 1:
            return 0
        return 1

    def f_status_bar_cust(self) -> int:
        """20. StatusBarCust: Status bar tampering."""
        if 'onmouseover' in self.normalized_url.lower() or 'window.status' in self.normalized_url.lower():
            self.indicators.append("Status bar manipulation script detected in URL")
            return -1
        return 1

    def f_disable_right_click(self) -> int:
        """21. DisableRightClick: Right click disabling."""
        if 'event.button==2' in self.normalized_url.lower() or 'contextmenu' in self.normalized_url.lower():
            self.indicators.append("Right-click disabling script found in URL parameters")
            return -1
        return 1

    def f_using_popup_window(self) -> int:
        """22. UsingPopupWindow: Popup trigger script."""
        if 'alert(' in self.normalized_url.lower() or 'window.open(' in self.normalized_url.lower():
            self.indicators.append("Popup trigger script in URL")
            return -1
        return 1

    def f_iframe_redirection(self) -> int:
        """23. IframeRedirection: Invisible iframe."""
        if '<iframe' in self.normalized_url.lower() or 'frameborder' in self.normalized_url.lower():
            self.indicators.append("Invisible iframe injection detected in URL")
            return -1
        return 1

    def f_age_of_domain(self) -> int:
        """24. AgeofDomain: 1 if mature domain, -1 if young/disposable."""
        if self.is_known_trusted_domain():
            return 1
        tld = self.hostname.split('.')[-1] if '.' in self.hostname else ''
        if tld in SUSPICIOUS_TLDS or self.is_brand_impersonation() or self.is_ip():
            return -1
        return 1

    def f_dns_recording(self) -> int:
        """25. DNSRecording: 1 if valid domain format, -1 if malformed."""
        if len(self.hostname) > 2 and '.' in self.hostname:
            return 1
        return -1

    def f_website_traffic(self) -> int:
        """26. WebsiteTraffic: 1 if high traffic/established, 0 medium, -1 low/unranked."""
        if self.is_known_trusted_domain():
            return 1
        kw_matches = [w for w in SUSPICIOUS_KEYWORDS if w in self.normalized_url.lower()]
        if len(kw_matches) >= 2:
            self.indicators.append(f"Multiple security/banking lure keywords: {', '.join(kw_matches[:3])}")
            return -1
        elif len(kw_matches) == 1 or self.is_brand_impersonation():
            return -1
        return 0

    def f_page_rank(self) -> int:
        """27. PageRank: 1 if trusted domain, -1 if squatted/unranked."""
        if self.is_known_trusted_domain():
            return 1
        tld = self.hostname.split('.')[-1] if '.' in self.hostname else ''
        if tld in SUSPICIOUS_TLDS or self.is_brand_impersonation() or self.is_ip():
            return -1
        return 1

    def f_google_index(self) -> int:
        """28. GoogleIndex: 1 if indexed, -1 if deceptive brand imitation."""
        if self.is_known_trusted_domain():
            return 1
        if self.is_brand_impersonation():
            self.indicators.append("Brand impersonation / deceptive domain structure")
            return -1
        tld = self.hostname.split('.')[-1] if '.' in self.hostname else ''
        if tld in SUSPICIOUS_TLDS or '-' in self.hostname or self.is_ip():
            return -1
        return 1

    def f_links_pointing_to_page(self) -> int:
        """29. LinksPointingToPage: 1 if well-linked, 0 neutral, -1 isolated."""
        if self.is_known_trusted_domain():
            return 1
        if self.is_brand_impersonation() or self.is_ip():
            return -1
        tld = self.hostname.split('.')[-1] if '.' in self.hostname else ''
        if tld in SUSPICIOUS_TLDS:
            return -1
        return 1

    def f_stats_report(self) -> int:
        """30. StatsReport: -1 if matching known malicious IP/domain patterns, 1 otherwise."""
        if self.hostname in KNOWN_MALICIOUS_IPS:
            self.indicators.append("Host matches known malicious IP blacklist")
            return -1
        return 1

    def extract_features(self) -> List[int]:
        """
        Extract all 30 features in the exact canonical order expected by newmodel.pkl.
        """
        self.indicators.clear()
        self.highlights.clear()

        features = [
            self.f_using_ip(),              # 1. UsingIP
            self.f_long_url(),              # 2. LongURL
            self.f_short_url(),             # 3. ShortURL
            self.f_symbol_at(),             # 4. Symbol@
            self.f_redirecting(),           # 5. Redirecting//
            self.f_prefix_suffix(),         # 6. PrefixSuffix-
            self.f_sub_domains(),           # 7. SubDomains
            self.f_https(),                 # 8. HTTPS
            self.f_domain_reg_len(),        # 9. DomainRegLen
            self.f_favicon(),               # 10. Favicon
            self.f_non_std_port(),          # 11. NonStdPort
            self.f_https_domain_url(),      # 12. HTTPSDomainURL
            self.f_request_url(),           # 13. RequestURL
            self.f_anchor_url(),            # 14. AnchorURL
            self.f_links_in_script_tags(),  # 15. LinksInScriptTags
            self.f_server_form_handler(),   # 16. ServerFormHandler
            self.f_info_email(),            # 17. InfoEmail
            self.f_abnormal_url(),          # 18. AbnormalURL
            self.f_website_forwarding(),    # 19. WebsiteForwarding
            self.f_status_bar_cust(),       # 20. StatusBarCust
            self.f_disable_right_click(),   # 21. DisableRightClick
            self.f_using_popup_window(),    # 22. UsingPopupWindow
            self.f_iframe_redirection(),    # 23. IframeRedirection
            self.f_age_of_domain(),         # 24. AgeofDomain
            self.f_dns_recording(),         # 25. DNSRecording
            self.f_website_traffic(),       # 26. WebsiteTraffic
            self.f_page_rank(),             # 27. PageRank
            self.f_google_index(),          # 28. GoogleIndex
            self.f_links_pointing_to_page(),# 29. LinksPointingToPage
            self.f_stats_report()           # 30. StatsReport
        ]

        if not self.indicators:
            self.highlights.append("No major phishing indicators detected.")
            self.highlights.append("Standard domain and protocol structure.")

        return features

    def get_feature_dict(self) -> Dict[str, int]:
        """Return a dictionary of feature name -> feature value."""
        feats = self.extract_features()
        return dict(zip(self.FEATURE_NAMES, feats))
