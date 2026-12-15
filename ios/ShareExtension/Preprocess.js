var Preprocess = function() {};
Preprocess.prototype = {
  run: function(args) {
    try {
      var m=function(s){var e=document.querySelector(s);return e?(e.getAttribute("content")||"").trim():""};
      var ld={};try{document.querySelectorAll('script[type="application/ld+json"]').forEach(function(s){if(ld.name)return;var d=JSON.parse(s.textContent);var a=Array.isArray(d)?d:(d["@graph"]||[d]);a.forEach(function(x){if(!ld.name&&/Product|Offer|RealEstate|Residence|House|Apartment/i.test([].concat(x["@type"]).join(" ")))ld=x})})}catch(e){}
      var of=[].concat(ld.offers||[])[0]||{};var li=[].concat(ld.image||[])[0];var ad=ld.address||{};
      var img=m('meta[property="og:image"]')||m('meta[name="twitter:image"]')||(typeof li=="string"?li:(li&&li.url)||"");
      if(!img){var big=[].slice.call(document.images).filter(function(i){return i.naturalWidth>=200}).sort(function(a,b){return b.naturalWidth*b.naturalHeight-a.naturalWidth*a.naturalHeight})[0];img=big?big.currentSrc||big.src:""}
      try{img=img?new URL(img,location.href).href:""}catch(e){}
      var info={url:location.href,host:location.hostname.replace(/^www\./,""),
      title:(m('meta[property="og:title"]')||ld.name||document.title).slice(0,200),
      description:(m('meta[property="og:description"]')||m('meta[name="description"]')).slice(0,300),
      image:img,price:of.price?(of.price+" "+(of.priceCurrency||"")).trim():"",
      brand:((ld.brand&&(ld.brand.name||ld.brand))||m('meta[property="og:site_name"]')||"").toString().slice(0,80),
      address:typeof ad=="string"?ad:[ad.postalCode,ad.addressLocality].filter(Boolean).join(" "),
      text:((document.querySelector("main")||document.body).innerText||"").replace(/\s+/g," ").slice(0,2500)};
      args.completionFunction(info);
    } catch (e) { args.completionFunction({ url: location.href, title: document.title }); }
  }
};
var ExtensionPreprocessingJS = new Preprocess;
