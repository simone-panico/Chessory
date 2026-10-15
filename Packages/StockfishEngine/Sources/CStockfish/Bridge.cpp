#include "CStockfish.h"

#include <filesystem>
#include <mutex>
#include <sstream>
#include <string>

#include "attacks.h"
#include "engine.h"
#include "misc.h"
#include "position.h"
#include "score.h"

using namespace Stockfish;

struct SFEngine {
    Engine engine;

    explicit SFEngine(const char *networkDirectory) :
        engine(std::filesystem::path(networkDirectory) / "stockfish") {}
};

SFEngine *sf_create(const char *networkDirectory, void *context, SFInfoCallback onInfo, SFFinishedCallback onFinished) {
    static std::once_flag once;
    std::call_once(once, [] {
        Attacks::init();
        Position::init();
    });

    auto *sf = new SFEngine(networkDirectory);
    sf->engine.set_on_verify_network([](std::string_view) {});
    sf->engine.set_on_start([] {});
    sf->engine.set_on_iter([](const Engine::InfoIter &) {});
    sf->engine.set_on_update_no_moves([](const Engine::InfoShort &) {});
    sf->engine.set_on_update_full([=](const Engine::InfoFull &info) {
        bool isMate = info.score.is<Score::Mate>();
        int  value;
        if (isMate)
        {
            int plies = info.score.get<Score::Mate>().plies;
            value     = (plies > 0 ? plies + 1 : plies) / 2;
        }
        else if (info.score.is<Score::Tablebase>())
        {
            auto tb = info.score.get<Score::Tablebase>();
            value   = (tb.win ? 20000 : -20000) - tb.plies;
        }
        else
            value = info.score.get<Score::InternalUnits>().value;
        onInfo(context, info.depth, (int) info.multiPV, isMate, value, std::string(info.pv).c_str());
    });
    sf->engine.set_on_bestmove([=](std::string_view, std::string_view) { onFinished(context); });
    return sf;
}

void sf_set_option(SFEngine *sf, const char *name, const char *value) {
    std::istringstream command(std::string("name ") + name + " value " + value);
    sf->engine.get_options().setoption(command);
}

bool sf_set_position(SFEngine *sf, const char *fen) {
    sf->engine.stop();
    sf->engine.wait_for_search_finished();
    return !sf->engine.set_position(fen, {}).has_value();
}

void sf_go_depth(SFEngine *sf, int depth) {
    Search::LimitsType limits;
    limits.startTime = now();
    limits.depth     = depth;
    sf->engine.go(limits);
}

void sf_stop(SFEngine *sf) { sf->engine.stop(); }

void sf_destroy(SFEngine *sf) {
    sf->engine.stop();
    delete sf;
}
